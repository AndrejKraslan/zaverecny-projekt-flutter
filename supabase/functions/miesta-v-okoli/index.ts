type Miesto = {
  id: string;
  nazov: string;
  kluc: string;
  hodnota: string;
  lat: number;
  lon: number;
};

type Kandidat = { miesto: Miesto; vzdialenost: number };

const MAX_PLACES = 100;
const DEFAULT_RADIUS = 1500;

const GEOAPIFY_GROUPS: [string, string][] = [
  ["jedlo a pitie", "catering"],
  ["obchody", "commercial"],
  ["kultúra a šport", "entertainment,leisure,sport,activity"],
  ["pamiatky a príroda", "tourism,heritage,memorial,religion,natural,national_park"],
  ["služby", "education,childcare,healthcare,office,service,emergency,amenity"],
  ["doprava", "public_transport,railway,airport,parking,rental"],
  [
    "ostatné",
    "accommodation,building,man_made,adult,beach,camping,pet,power,production,ski,waterway,maritime",
  ],
];

const GROUP_LIMIT = 20;

const PARALLEL_REQUESTS = 3;

const CATEGORY_KEYS = [
  "tourism", "historic", "amenity", "shop", "leisure", "office", "healthcare",
  "craft", "sport", "emergency", "public_transport", "railway", "aeroway",
  "highway", "man_made", "natural", "waterway", "building", "landuse",
];

const GEOAPIFY_TO_OSM: Record<string, string> = {
  accommodation: "tourism", activity: "leisure", adult: "amenity",
  airport: "aeroway", amenity: "amenity", beach: "natural",
  building: "building", camping: "tourism", catering: "amenity",
  childcare: "amenity", commercial: "shop", education: "amenity",
  emergency: "emergency", entertainment: "amenity", healthcare: "healthcare",
  heritage: "historic", leisure: "leisure", man_made: "man_made",
  maritime: "leisure", memorial: "historic", national_park: "leisure",
  natural: "natural", office: "office", parking: "amenity", pet: "shop",
  power: "man_made", production: "man_made", public_transport: "public_transport",
  railway: "railway", religion: "amenity", rental: "amenity",
  service: "amenity", ski: "leisure", sport: "leisure", tourism: "tourism",
  waterway: "waterway",
};

const OSM_TYPES: Record<string, string> = { n: "node", w: "way", r: "relation" };

const round3 = (value: number) => Math.round(value * 1000) / 1000;
const sleep = (ms: number) => new Promise((resolve) => setTimeout(resolve, ms));

function distanceInMeters(lat1: number, lon1: number, lat2: number, lon2: number): number {
  const rad = (deg: number) => (deg * Math.PI) / 180;
  const dLat = rad(lat2 - lat1);
  const dLon = rad(lon2 - lon1);
  const a = Math.sin(dLat / 2) ** 2 +
    Math.cos(rad(lat1)) * Math.cos(rad(lat2)) * Math.sin(dLon / 2) ** 2;
  return 2 * 6371000 * Math.asin(Math.sqrt(a));
}

function geoapifyToPlace(feature: any): Miesto | null {
  const p = feature?.properties ?? {};
  const name = typeof p.name === "string" ? p.name.trim() : "";
  if (!name || typeof p.lat !== "number" || typeof p.lon !== "number") return null;

  const raw = p.datasource?.raw ?? {};
  let kluc = CATEGORY_KEYS.find((key) => typeof raw[key] === "string");
  let hodnota = kluc ? String(raw[kluc]) : "";
  if (!kluc) {
    const category: string = Array.isArray(p.categories) ? p.categories[0] ?? "" : "";
    const parts = category.split(".");
    kluc = GEOAPIFY_TO_OSM[parts[0]] ?? "ine";
    hodnota = parts[0] === "parking" ? "parking" : parts[parts.length - 1] ?? "";
  }

  const id = raw.osm_id && raw.osm_type
    ? `${OSM_TYPES[raw.osm_type] ?? raw.osm_type}/${raw.osm_id}`
    : `geoapify/${p.place_id}`;

  return { id, nazov: name, kluc, hodnota, lat: p.lat, lon: p.lon };
}

async function fetchGroup(
  apiKey: string,
  categories: string,
  lat: number,
  lon: number,
  radius: number,
): Promise<Kandidat[]> {
  const url = new URL("https://api.geoapify.com/v2/places");
  url.searchParams.set("categories", categories);
  url.searchParams.set("filter", `circle:${lon},${lat},${radius}`);
  url.searchParams.set("bias", `proximity:${lon},${lat}`);
  url.searchParams.set("limit", String(GROUP_LIMIT));
  url.searchParams.set("apiKey", apiKey);

  let response = await fetch(url, { signal: AbortSignal.timeout(10000) });
  if (response.status === 429) {
    await response.body?.cancel();
    await sleep(1100);
    response = await fetch(url, { signal: AbortSignal.timeout(10000) });
  }
  const text = await response.text();
  if (!response.ok) throw new Error(`HTTP ${response.status}: ${text.slice(0, 200)}`);

  const json = JSON.parse(text);
  const features = Array.isArray(json.features) ? json.features : [];
  const result: Kandidat[] = [];
  for (const feature of features) {
    const miesto = geoapifyToPlace(feature);
    if (!miesto) continue;
    const d = feature?.properties?.distance;
    const vzdialenost = typeof d === "number" ? d : distanceInMeters(lat, lon, miesto.lat, miesto.lon);
    result.push({ miesto, vzdialenost });
  }
  return result;
}

async function fetchFromGeoapify(apiKey: string, lat: number, lon: number, radius: number): Promise<Miesto[]> {
  const started = Date.now();
  const counts: string[] = [];
  const errors: string[] = [];
  const byId = new Map<string, Kandidat>();

  for (let i = 0; i < GEOAPIFY_GROUPS.length; i += PARALLEL_REQUESTS) {
    const batch = GEOAPIFY_GROUPS.slice(i, i + PARALLEL_REQUESTS);
    const results = await Promise.allSettled(
      batch.map(([, categories]) => fetchGroup(apiKey, categories, lat, lon, radius)),
    );
    results.forEach((result, j) => {
      const group = batch[j][0];
      if (result.status === "rejected") {
        errors.push(`${group}: ${result.reason}`);
        counts.push(`${group} chyba`);
        return;
      }
      counts.push(`${group} ${result.value.length}`);
      for (const kandidat of result.value) {
        if (!byId.has(kandidat.miesto.id)) byId.set(kandidat.miesto.id, kandidat);
      }
    });
  }
  if (errors.length === GEOAPIFY_GROUPS.length) {
    throw new Error(`Geoapify: ${errors.join(" | ")}`);
  }

  const places = [...byId.values()]
    .sort((a, b) => a.vzdialenost - b.vzdialenost)
    .slice(0, MAX_PLACES)
    .map((kandidat) => kandidat.miesto);
  console.log(
    `Geoapify za ${Date.now() - started} ms (r=${radius} m): ${counts.join(", ")} → ${places.length} miest; ` +
      `najbližšie: ${places.slice(0, 8).map((p) => p.nazov).join(", ")}`,
  );
  if (errors.length > 0) console.warn(`Geoapify – zlyhané skupiny: ${errors.join(" | ")}`);
  return places;
}

function jsonResponse(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "Content-Type": "application/json; charset=utf-8" },
  });
}

Deno.serve(async (req: Request) => {
  try {
    const { lat, lon, radius } = await req.json();
    if (typeof lat !== "number" || typeof lon !== "number") {
      return jsonResponse({ error: "Chýba poloha (lat, lon)." }, 400);
    }
    const apiKey = Deno.env.get("GEOAPIFY_API_KEY");
    if (!apiKey) throw new Error("chýba GEOAPIFY_API_KEY");

    const r = Math.min(Math.max(Number(radius) || DEFAULT_RADIUS, 100), 5000);
    const places = await fetchFromGeoapify(apiKey, round3(lat), round3(lon), r);
    return jsonResponse({ places, zdroj: "geoapify" });
  } catch (error) {
    console.error("Miesta sa nepodarilo načítať:", error);
    return jsonResponse({ error: String(error) }, 502);
  }
});
