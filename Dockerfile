# stage 1: builder
FROM golang:1.22 AS builder

WORKDIR /src

COPY app/go.mod ./
RUN go mod download

COPY app/ ./
ARG VERSION=dev
RUN CGO_ENABLED=0 go build -ldflags "-X main.version=${VERSION}" -o /out/app .

# stage 2: runtime
FROM gcr.io/distroless/static:nonroot

COPY --from=builder /out/app /app

EXPOSE 8080
ENTRYPOINT ["/app"]