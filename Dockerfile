# stage 1: builder
FROM golang:1.23 AS builder

WORKDIR /src

COPY app/go.mod app/go.sum ./
RUN go mod download

COPY app/ ./
ARG VERSION=dev
RUN CGO_ENABLED=0 go build -ldflags "-X main.version=${VERSION}" -o /out/app .

# stage 2: runtime
FROM gcr.io/distroless/static:nonroot

COPY --from=builder /out/app /app

EXPOSE 8080
ENTRYPOINT ["/app"]