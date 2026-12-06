FROM golang:1.25.1 AS builder
WORKDIR /app
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build -ldflags="-s -w" -o server ./cmd/app/main.go


FROM alpine:3.21
WORKDIR /app
COPY --from=builder /app/server server
COPY --from=builder /app/web ./web
COPY wait-for-it.sh .
ENTRYPOINT ["./server"]
