#!/bin/bash

set -euo pipefail

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

ENV_FILE=".env"
ENV_TEMPLATE=".env.template"

# Function to print colored messages
print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if .env exists, if not create from template
if [ ! -f "${ENV_FILE}" ]; then
    if [ -f "${ENV_TEMPLATE}" ]; then
        print_warning ".env file not found. Copying from template..."
        cp "${ENV_TEMPLATE}" "${ENV_FILE}"
        print_warning "Please edit .env file with your configuration!"
        print_info "Opening .env in editor..."
        sleep 5
        ${EDITOR:-vi} "${ENV_FILE}"
    else
        print_error ".env.template not found! Cannot create configuration."
        exit 1
    fi
fi

# Source environment variables
print_info "Loading environment variables..."
source "${ENV_FILE}"

# Validate required environment variables
if [ -z "${ENDPOINT_URL:-}" ]; then
    print_error "ENDPOINT_URL is not set in .env file!"
    exit 1
fi

if [ -z "${LETSENCRYPT_EMAIL:-}" ]; then
    print_warning "LETSENCRYPT_EMAIL is not set. Using default."
fi

# Prepare Traefik data directory
print_info "Setting up Traefik configuration..."
mkdir -p ./traefik-data
touch ./traefik-data/acme.json
chmod 600 ./traefik-data/acme.json

# Check if Docker is running
if ! docker info > /dev/null 2>&1; then
    print_error "Docker is not running. Please start Docker and try again."
    exit 1
fi

# Force stop any existing containers
print_info "Stopping any existing containers..."
docker compose down

# Start services
print_info "Starting services with Docker Compose..."
print_info "This may take up to 10 minutes..."
docker compose up -d

echo ""

# Initialize superuser account
print_info "Initializing superuser account..."
print_warning "Please follow the prompts to create your admin user:"
docker compose exec backend poetry run python manage.py createsuperuser

# Final success message
echo ""
print_info "🚀 CISO Assistant is ready!"
print_info "Connect to CISO Assistant on https://${ENDPOINT_URL}"
echo ""
print_info "For successive runs, you can use: docker compose up -d"
print_info "To stop services, use: docker compose down"
print_info "To view logs, use: docker compose logs -f"
