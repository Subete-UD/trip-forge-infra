# Plantilla de imagen para un servicio Go de trip-forge (un servicio por repositorio).
# Copiar a la raíz del repo y cambiar `servicio` por la carpeta del main en ./cmd.
#   docker build -t trip-forge/servicio .

# Etapa de compilación: toolchain completo de Go, se descarta al final.
FROM golang:1.27 AS build
WORKDIR /src
# Primero solo los módulos: esta capa queda en caché mientras go.mod y go.sum no cambien.
COPY go.mod go.sum ./
RUN go mod download
COPY cmd ./cmd
COPY internal ./internal
# CAMBIAR: carpeta con el main del servicio (rutas-crud o rutas-mid).
# Binario estático (sin CGO) para correr en una imagen sin libc.
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/app ./cmd/servicio

# Etapa final: solo el binario, sin shell ni gestor de paquetes, usuario sin privilegios.
FROM gcr.io/distroless/static-debian12:nonroot
COPY --from=build /out/app /app
# Por defecto el proceso escucha en 127.0.0.1; dentro del contenedor debe escuchar en todas las interfaces.
ENV HTTP_ADDR=:8080
EXPOSE 8080
USER nonroot:nonroot
ENTRYPOINT ["/app"]
