#!/bin/bash

# Docker Run Script for EPUB Newspaper Generator API Service
# Runs the Docker container to start the API service

set -euo pipefail

# Script configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
IMAGE_NAME="epub-newspaper-api"
IMAGE_TAG="latest"
CONTAINER_NAME="epub-newspaper-api-service"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1" >&2
}

# Help function
show_help() {
    cat << EOF
Docker Run Script for EPUB Newspaper Generator API Service

USAGE:
    $0 [OPTIONS]

OPTIONS:
    -t, --tag TAG          Docker image tag (default: $IMAGE_TAG)
    -n, --name NAME        Docker image name (default: $IMAGE_NAME)
    -p, --port PORT        Host port to bind to (default: 5000)
    --container-name NAME  Container name (default: $CONTAINER_NAME)
    --detach               Run container in background
    --cleanup              Remove container after completion
    --verbose              Enable verbose output
    -h, --help             Show this help message

EXAMPLES:
    $0                                  # Run API on port 5000
    $0 --port 8080 --detach             # Run in background on port 8080
    $0 --verbose --cleanup              # Verbose output with cleanup

DESCRIPTION:
    This script runs the Docker container to start the EPUB newspaper generator
    API service. The service accepts zip file uploads containing HTML/CSS files
    and returns EPUB files. Access the API at http://localhost:PORT

EOF
}

# Parse command line arguments
HOST_PORT=5000
DETACH=false
CLEANUP=false
VERBOSE=false

while [[ $# -gt 0 ]]; do
    case $1 in
        -t|--tag)
            IMAGE_TAG="$2"
            shift 2
            ;;
        -n|--name)
            IMAGE_NAME="$2"
            shift 2
            ;;
        -p|--port)
            HOST_PORT="$2"
            shift 2
            ;;
        --container-name)
            CONTAINER_NAME="$2"
            shift 2
            ;;
        --detach)
            DETACH=true
            shift
            ;;
        --cleanup)
            CLEANUP=true
            shift
            ;;
        --verbose)
            VERBOSE=true
            shift
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        *)
            log_error "Unknown option: $1"
            show_help
            exit 1
            ;;
    esac
done

# Check Docker availability
check_docker() {
    log_info "Checking Docker availability..."
    
    if ! command -v docker &> /dev/null; then
        log_error "Docker is not installed or not in PATH"
        exit 1
    fi
    
    if ! docker info &> /dev/null; then
        log_error "Docker daemon is not running or not accessible"
        exit 1
    fi
    
    log_success "Docker is available"
}

# Verify Docker image exists
check_image() {
    log_info "Checking Docker image: $IMAGE_NAME:$IMAGE_TAG"
    
    if ! docker image inspect "$IMAGE_NAME:$IMAGE_TAG" &> /dev/null; then
        log_error "Docker image $IMAGE_NAME:$IMAGE_TAG not found"
        log_info "Please build the image first: ./scripts/build.sh"
        exit 1
    fi
    
    log_success "Docker image found"
}

# Validate port
validate_port() {
    log_info "Validating port configuration..."
    
    # Check if port is valid
    if ! [[ "$HOST_PORT" =~ ^[0-9]+$ ]] || [ "$HOST_PORT" -lt 1 ] || [ "$HOST_PORT" -gt 65535 ]; then
        log_error "Invalid port: $HOST_PORT. Port must be between 1 and 65535."
        exit 1
    fi
    
    # Check if port is already in use
    if command -v lsof &> /dev/null; then
        if lsof -Pi :$HOST_PORT -sTCP:LISTEN -t >/dev/null ; then
            log_warning "Port $HOST_PORT is already in use"
        fi
    fi
    
    log_success "Port $HOST_PORT is available"
    
    if [[ "$VERBOSE" == true ]]; then
        log_info "API will be available at: http://localhost:$HOST_PORT"
    fi
}

# Clean up any existing container
cleanup_container() {
    if docker ps -a --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
        log_info "Removing existing container: $CONTAINER_NAME"
        docker rm -f "$CONTAINER_NAME" &> /dev/null || true
    fi
}

# Run Docker container
run_container() {
    log_info "Starting API service container..."
    
    # Prepare run command
    local run_cmd=(
        docker run
        --name "$CONTAINER_NAME"
        -p "$HOST_PORT:5000"
    )
    
    if [[ "$CLEANUP" == true ]]; then
        run_cmd+=(--rm)
    fi
    
    if [[ "$DETACH" == true ]]; then
        run_cmd+=(-d)
    fi
    
    if [[ "$VERBOSE" == true ]]; then
        run_cmd+=(-e VERBOSE=true)
    fi
    
    run_cmd+=("$IMAGE_NAME:$IMAGE_TAG")
    
    log_info "Starting API service..."
    if [[ "$VERBOSE" == true ]]; then
        echo "Command: ${run_cmd[*]}"
    fi
    
    # Execute container
    if "${run_cmd[@]}"; then
        if [[ "$DETACH" == true ]]; then
            log_success "API service started in background"
        else
            log_success "API service started"
        fi
    else
        log_error "Failed to start API service"
        exit 1
    fi
}

# Verify API service
verify_api_service() {
    if [[ "$DETACH" == true ]]; then
        log_info "Verifying API service is running..."
        
        # Wait a bit for the service to start
        sleep 3
        
        # Check if container is running
        if docker ps --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
            log_success "Container is running"
            
            # Try to reach the health endpoint
            if command -v curl &> /dev/null; then
                local max_attempts=10
                local attempt=1
                
                while [[ $attempt -le $max_attempts ]]; do
                    if curl -f -s "http://localhost:$HOST_PORT/health" > /dev/null 2>&1; then
                        log_success "API service is responding"
                        return 0
                    fi
                    
                    if [[ $attempt -eq $max_attempts ]]; then
                        log_warning "API service may still be starting up"
                        return 0
                    fi
                    
                    sleep 2
                    ((attempt++))
                done
            else
                log_info "Install curl to verify API health endpoint"
            fi
        else
            log_error "Container is not running"
            exit 1
        fi
    else
        log_info "API service running in foreground mode"
        log_info "Use Ctrl+C to stop the service"
    fi
}

# Show completion summary
show_summary() {
    if [[ "$DETACH" == true ]]; then
        log_success "EPUB Newspaper Generator API service is running!"
    else
        log_success "EPUB Newspaper Generator API service started!"
    fi
    echo
    echo "API Details:"
    echo "  Service URL: http://localhost:$HOST_PORT"
    echo "  Health Check: http://localhost:$HOST_PORT/health"
    echo "  Container: $CONTAINER_NAME"
    echo
    echo "API Endpoints:"
    echo "  GET  /health  - Health check"
    echo "  POST /convert - Upload zip file and get EPUB back"
    echo
    echo "Usage Examples:"
    echo "  # Health check"
    echo "  curl http://localhost:$HOST_PORT/health"
    echo
    echo "  # Convert newspaper (replace 'your-files.zip' with your zip file)"
    echo "  curl -X POST -F 'file=@your-files.zip' http://localhost:$HOST_PORT/convert -o newspaper.epub"
    echo
    echo "Testing:"
    echo "  - Run: ./scripts/test.sh to test the API"
    echo "  - Or test manually using the curl examples above"
    echo
    
    if [[ "$CLEANUP" != true && "$DETACH" == true ]]; then
        echo "Container Management:"
        echo "  - View logs: docker logs $CONTAINER_NAME"
        echo "  - Stop service: docker stop $CONTAINER_NAME"
        echo "  - Remove container: docker rm $CONTAINER_NAME"
    elif [[ "$DETACH" != true ]]; then
        echo "Service Control:"
        echo "  - Press Ctrl+C to stop the service"
    fi
}

# Main execution
main() {
    log_info "Starting EPUB newspaper API service..."
    
    check_docker
    check_image
    validate_port
    cleanup_container
    run_container
    verify_api_service
    show_summary
}

# Error handling
trap 'log_error "Run script failed on line $LINENO"' ERR

# Run main function
main "$@"