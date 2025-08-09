FROM golang:1.26-alpine AS build
WORKDIR /src
COPY go/go.mod go/main.go go/index.html ./
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /clock .

FROM scratch
WORKDIR /app/go
COPY --from=build /clock /clock
COPY web/ /app/web/
USER 10001:10001
EXPOSE 8080
HEALTHCHECK --interval=10s --timeout=3s CMD ["/clock", "healthcheck"]
ENTRYPOINT ["/clock"]
