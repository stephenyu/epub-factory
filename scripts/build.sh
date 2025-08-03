#!/bin/bash

# Docker Build Script for EPUB Newspaper Generator API Service
# Builds the Docker image for the newspaper conversion API service

set -euo pipefail

# Script configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
IMAGE_NAME="epub-newspaper-api"
IMAGE_TAG="latest"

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

# Format bytes to human-readable size (IEC binary units)
# Compatible alternative to 'numfmt --to=iec' for macOS
format_bytes() {
    local bytes=$1
    local -a units=("B" "KiB" "MiB" "GiB" "TiB" "PiB")
    local unit=0
    local size=$bytes
    
    # Calculate appropriate unit using only bash arithmetic
    while (( size >= 1024 )) && (( unit < ${#units[@]} - 1 )); do
        size=$((size / 1024))
        ((unit++))
    done
    
    # For more precise calculation when size was divided
    if (( unit > 0 )); then
        # Recalculate with decimal precision using awk (more portable than bc)
        local precise_size
        precise_size=$(awk "BEGIN {printf \"%.1f\", $bytes / (1024^$unit)}")
        printf "%s%s" "$precise_size" "${units[$unit]}"
    else
        printf "%d%s" "$size" "${units[$unit]}"
    fi
}

# Help function
show_help() {
    cat << EOF
Docker Build Script for EPUB Newspaper Generator API Service

USAGE:
    $0 [OPTIONS]

OPTIONS:
    -t, --tag TAG          Docker image tag (default: $IMAGE_TAG)
    -n, --name NAME        Docker image name (default: $IMAGE_NAME)
    --no-cache             Build without using Docker cache
    --verbose              Enable verbose Docker build output
    -h, --help             Show this help message

EXAMPLES:
    $0                                  # Build with defaults
    $0 --tag v1.0                       # Build with custom tag
    $0 --no-cache --verbose             # Clean build with verbose output

DESCRIPTION:
    This script builds the Docker image for the EPUB newspaper generator API service.
    It includes all necessary dependencies (Calibre, Flask, utilities) and sets up
    the proper working environment for the API service that accepts zip uploads
    and returns EPUB files.

EOF
}

# Parse command line arguments
NO_CACHE=false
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
        --no-cache)
            NO_CACHE=true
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

# Validate project structure
validate_project() {
    log_info "Validating project structure..."
    
    local required_files=(
        "Dockerfile"
        "app.py"
        "requirements.txt"
        "src/newspaper.html"
        "src/newspaper.css"
        "scripts/convert-to-epub.sh"
    )
    
    for file in "${required_files[@]}"; do
        if [[ ! -f "$PROJECT_ROOT/$file" ]]; then
            log_error "Required file missing: $file"
            exit 1
        fi
    done
    
    log_success "Project structure validated"
}

# Build Docker image
build_image() {
    log_info "Building Docker image: $IMAGE_NAME:$IMAGE_TAG"
    
    # Change to project root for build context
    cd "$PROJECT_ROOT"
    
    # Prepare build command
    local build_cmd=(docker build)
    
    if [[ "$NO_CACHE" == true ]]; then
        build_cmd+=(--no-cache)
        log_info "Building without cache"
    fi
    
    if [[ "$VERBOSE" == true ]]; then
        build_cmd+=(--progress=plain)
        log_info "Verbose build output enabled"
    fi
    
    build_cmd+=(
        -t "$IMAGE_NAME:$IMAGE_TAG"
        -f Dockerfile
        .
    )
    
    log_info "Running build command..."
    echo "Command: ${build_cmd[*]}"
    
    # Execute build
    if "${build_cmd[@]}"; then
        log_success "Docker image built successfully"
    else
        log_error "Docker build failed"
        exit 1
    fi
}

# Verify build
verify_build() {
    log_info "Verifying Docker image..."
    
    # Check if image exists
    if docker image inspect "$IMAGE_NAME:$IMAGE_TAG" &> /dev/null; then
        log_success "Image $IMAGE_NAME:$IMAGE_TAG exists"
        
        # Get image size
        local image_size
        image_size=$(format_bytes "$(docker image inspect "$IMAGE_NAME:$IMAGE_TAG" --format='{{.Size}}')")
        log_info "Image size: $image_size"
        
        # Quick test run
        log_info "Testing image with quick validation..."
        if docker run --rm "$IMAGE_NAME:$IMAGE_TAG" --help &> /dev/null; then
            log_success "Image test passed"
        else
            log_warning "Image test failed, but image exists"
        fi
    else
        log_error "Image verification failed"
        exit 1
    fi
}

# Show build summary
show_summary() {
    log_success "Build completed successfully!"
    echo
    echo "Image Details:"
    echo "  Name: $IMAGE_NAME"
    echo "  Tag: $IMAGE_TAG"
    echo "  Full name: $IMAGE_NAME:$IMAGE_TAG"
    echo
    echo "Next steps:"
    echo "  Start API: ./scripts/run.sh"
    echo "  Test API: ./scripts/test.sh"
    echo "  Manual run: docker run --rm -p 5000:5000 $IMAGE_NAME:$IMAGE_TAG"
}

# Main execution
main() {
    log_info "Starting Docker build process..."
    
    check_docker
    validate_project
    build_image
    verify_build
    show_summary
}

# Error handling
trap 'log_error "Build script failed on line $LINENO"' ERR

# Run main function
main "$@"