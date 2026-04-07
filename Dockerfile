# Build stage 
FROM golang:1.25-alpine AS builder

# Install build dependencies  
RUN apk add --no-cache git gcc musl-dev

# Set working directory
WORKDIR /app

# Copy go.mod and go.sum first for better layer caching
COPY go.mod go.sum ./

# Download dependencies
RUN go mod download

# Copy source code
COPY . .

# Build the application
# The main.go is in the root directory
RUN CGO_ENABLED=1 GOOS=linux go build -o gowebapp .

# Final stage
FROM alpine:latest

# Install runtime dependencies
# sqlite-libs is needed if you're using SQLite (which is in your dependencies)
RUN apk --no-cache add ca-certificates sqlite-libs libcap

# Create a non-root user to run the application
RUN adduser -D -g '' appuser

# Set working directory
WORKDIR /app

# Copy the binary from builder
COPY --from=builder /app/gowebapp .

# Copy static files, templates, and config
COPY --from=builder /app/static ./static
COPY --from=builder /app/template ./template
COPY --from=builder /app/config ./config

# Create data directory for SQLite or other data storage
RUN mkdir -p /data && chown -R appuser:appuser /app /data

# Give the binary the capability to bind to port 80
# RUN setcap 'cap_net_bind_service=+ep' /app/gowebapp

# Switch to non-root user
USER appuser

# Expose port (adjust if your app uses a different port) 
EXPOSE 8080

# Run the application
CMD ["./gowebapp"]
