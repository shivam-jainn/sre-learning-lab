FROM golang:1.21-alpine AS builder

WORKDIR /app

COPY go.mod go.sum ./
RUN go mod download

COPY main.go ./
RUN go mod tidy

RUN go build -trimpath -ldflags="-w" -o api-gateway .

FROM alpine:latest

WORKDIR /app
COPY --from=builder /app/api-gateway ./

EXPOSE 8080
CMD ["./api-gateway"]
