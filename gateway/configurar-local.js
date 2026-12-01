const { execFileSync } = require("node:child_process");
const fs = require("node:fs");
const path = require("node:path");
const YAML = require("yaml");

const contratosDir = path.join(__dirname, "..", "contratos");
const salidaDir = path.join(__dirname, "salida");
const destinoDir = "/config";

execFileSync(process.execPath, [path.join(__dirname, "generar-config.js")], { stdio: "inherit" });

const config = JSON.parse(fs.readFileSync(path.join(salidaDir, "krakend.json"), "utf8"));
const contratos = new Map(
  fs.readdirSync(contratosDir)
    .filter((archivo) => /\.ya?ml$/.test(archivo))
    .map((archivo) => [
      path.basename(archivo, path.extname(archivo)).replace(/\.openapi$/, ""),
      YAML.parse(fs.readFileSync(path.join(contratosDir, archivo), "utf8")),
    ]),
);

const endpoints = [];
const rutasRegistradas = new Set();

function agregarEndpoint(endpoint) {
  const clave = `${endpoint.method} ${endpoint.endpoint}`;
  if (rutasRegistradas.has(clave)) throw new Error(`Ruta de gateway duplicada: ${clave}`);
  rutasRegistradas.add(clave);
  endpoints.push(endpoint);
}

for (const endpoint of config.endpoints) {
  if (endpoint.endpoint === "/token") {
    agregarEndpoint(endpoint);
    continue;
  }

  const backend = endpoint.backend[0];
  const ruta = backend.url_pattern;
  const servicio = endpoint.endpoint.split("/")[1];
  const contrato = contratos.get(servicio.replace(/\.openapi$/, ""));
  const operacion = contrato.paths[ruta][endpoint.method.toLowerCase()];

  // El CRUD de Rutas ya llama directamente a este endpoint con su secreto interno.
  if (ruta.startsWith("/interno/")) continue;

  backend.method = endpoint.method;
  if (servicio.startsWith("rutas-")) {
    backend.extra_config["modifier/martian"]["header.Modifier"].name = "X-Cluster-Secret";
  }

  const parametros = [...(contrato.paths[ruta].parameters || []), ...(operacion.parameters || [])]
    .map((parametro) => parametro.$ref
      ? contrato.components.parameters[parametro.$ref.split("/").at(-1)]
      : parametro);
  endpoint.input_query_strings = [...new Set(parametros.filter((p) => p.in === "query").map((p) => p.name))];
  endpoint.input_headers.push("X-Request-Id");

  const validador = endpoint.extra_config?.["auth/validator"];
  if (validador) {
    validador.jwk_local_path = path.join(destinoDir, "jwks.json");
    // Reservas declara Bearer en OpenAPI. Los permisos locales distinguen lecturas y escrituras.
    if (servicio.startsWith("reservas-") && !validador.scopes.length) {
      validador.scopes = [endpoint.method === "GET" ? "reservas:leer" : "reservas:escribir"];
    }
    if (servicio.startsWith("rutas-")) {
      validador.propagate_claims = [["sub", "X-Usuario-Id"]];
    }
  }

  agregarEndpoint(endpoint);
  if (ruta !== "/health") agregarEndpoint({ ...endpoint, endpoint: ruta });
}

// Los contratos de Reservas documentan /health fuera de paths.
for (const [servicio, host] of [
  ["reservas-crud", process.env.RESERVAS_CRUD_URL],
  ["reservas-mid", process.env.RESERVAS_MID_URL],
]) {
  if (rutasRegistradas.has(`GET /${servicio}/health`)) continue;
  agregarEndpoint({
    endpoint: `/${servicio}/health`,
    method: "GET",
    output_encoding: "no-op",
    backend: [{ host: [host], url_pattern: "/health", encoding: "no-op" }],
  });
}

config.endpoints = endpoints;
config.timeout = "10s";
fs.copyFileSync(path.join(salidaDir, "jwks.json"), path.join(destinoDir, "jwks.json"));
fs.writeFileSync(path.join(destinoDir, "krakend.json"), JSON.stringify(config, null, 2));
console.log(`Gateway local configurado con ${endpoints.length} rutas`);
