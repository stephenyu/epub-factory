#!/bin/bash

# Test Script for EPUB Newspaper Generator API Service
# Validates the API service functionality and EPUB generation

set -euo pipefail

# Script configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
TEST_OUTPUT_DIR="$PROJECT_ROOT/test-output"
API_HOST="localhost"
API_PORT=5000

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Test results
TESTS_PASSED=0
TESTS_FAILED=0
TESTS_TOTAL=0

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

log_test_pass() {
    echo -e "${GREEN}[PASS]${NC} $1"
    ((TESTS_PASSED++))
    ((TESTS_TOTAL++))
}

log_test_fail() {
    echo -e "${RED}[FAIL]${NC} $1"
    ((TESTS_FAILED++))
    ((TESTS_TOTAL++))
}

# Help function
show_help() {
    cat << EOF
Test Script for EPUB Newspaper Generator API Service

USAGE:
    $0 [OPTIONS]

OPTIONS:
    --host HOST            API host (default: localhost)
    --port PORT            API port (default: 5000)
    --test-output DIR      Directory for test outputs (default: ./test-output)
    --start-service        Start the API service before testing
    --stop-service         Stop the API service after testing
    --clean                Clean test outputs before running
    --verbose              Enable verbose test output
    -h, --help             Show this help message

EXAMPLES:
    $0                                  # Test API on localhost:5000
    $0 --port 8080                      # Test API on different port
    $0 --start-service --stop-service   # Manage service lifecycle

DESCRIPTION:
    This script validates the EPUB newspaper generator API service by:
    1. Checking API health and availability
    2. Creating test zip files with newspaper content
    3. Testing file upload and conversion endpoints
    4. Validating returned EPUB files
    5. Testing error handling and edge cases

EOF
}

# Parse command line arguments
START_SERVICE=false
STOP_SERVICE=false
CLEAN=false
VERBOSE=false

while [[ $# -gt 0 ]]; do
    case $1 in
        --host)
            API_HOST="$2"
            shift 2
            ;;
        --port)
            API_PORT="$2"
            shift 2
            ;;
        --test-output)
            TEST_OUTPUT_DIR="$(realpath "$2")"
            shift 2
            ;;
        --start-service)
            START_SERVICE=true
            shift
            ;;
        --stop-service)
            STOP_SERVICE=true
            shift
            ;;
        --clean)
            CLEAN=true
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

# Verbose logging
verbose_log() {
    if [[ "$VERBOSE" == true ]]; then
        log_info "$1"
    fi
}

# Clean test outputs
clean_test_outputs() {
    if [[ "$CLEAN" == true ]]; then
        log_info "Cleaning test outputs..."
        rm -rf "$TEST_OUTPUT_DIR"
    fi
    mkdir -p "$TEST_OUTPUT_DIR"
}

# Start API service
start_api_service() {
    if [[ "$START_SERVICE" == true ]]; then
        log_info "Starting API service..."
        if "$SCRIPT_DIR/run.sh" --port "$API_PORT" --detach; then
            log_success "API service started"
            sleep 5  # Give service time to start
        else
            log_error "Failed to start API service"
            exit 1
        fi
    fi
}

# Stop API service
stop_api_service() {
    if [[ "$STOP_SERVICE" == true ]]; then
        log_info "Stopping API service..."
        if docker stop epub-newspaper-api-service &> /dev/null; then
            log_success "API service stopped"
        else
            log_warning "API service may not have been running"
        fi
    fi
}

# Create test zip file
create_test_zip() {
    local test_zip="$TEST_OUTPUT_DIR/test-newspaper.zip"
    local temp_dir="$TEST_OUTPUT_DIR/temp-zip-content"
    
    mkdir -p "$temp_dir"
    
    # Create test HTML file
    cat > "$temp_dir/newspaper.html" << 'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Test Hello World Daily</title>
</head>
<body>
    <header class="masthead">
        <h1>Hello World Daily</h1>
        <div class="publication-date">Test Edition</div>
    </header>
    
    <main>
        <section class="news-section">
            <h2>Breaking News</h2>
            <article>
                <h3>API Testing in Progress</h3>
                <p>This is a test article to verify the API conversion functionality. The system is working correctly if you can read this content in the generated EPUB file.</p>
            </article>
        </section>
        
        <section class="tech-section">
            <h2>Technology</h2>
            <article>
                <h3>Hello World Technology Stack</h3>
                <p>Our newspaper uses cutting-edge technology including Flask, Docker, and Calibre to deliver the best reading experience.</p>
            </article>
        </section>
    </main>
</body>
</html>
EOF

    # Create test CSS file
    cat > "$temp_dir/newspaper.css" << 'EOF'
/* Test CSS for Hello World Daily */
body {
    font-family: Georgia, serif;
    line-height: 1.6;
    margin: 0;
    padding: 20px;
    color: #333;
}

.masthead {
    text-align: center;
    border-bottom: 3px solid #333;
    margin-bottom: 30px;
    padding-bottom: 20px;
}

.masthead h1 {
    font-size: 2.5em;
    margin: 0;
    font-weight: bold;
}

.publication-date {
    font-style: italic;
    margin-top: 10px;
}

.news-section, .tech-section {
    margin-bottom: 30px;
}

.news-section h2, .tech-section h2 {
    color: #c41e3a;
    border-bottom: 2px solid #c41e3a;
    padding-bottom: 5px;
}

article {
    margin-bottom: 20px;
}

article h3 {
    color: #1e3a8a;
    margin-bottom: 10px;
}

article p {
    text-align: justify;
    margin-bottom: 15px;
}
EOF

    # Create zip file
    cd "$temp_dir"
    if zip -r "$test_zip" newspaper.html newspaper.css > /dev/null 2>&1; then
        verbose_log "Created test zip file: $test_zip"
        cd - > /dev/null
        rm -rf "$temp_dir"
        echo "$test_zip"
    else
        log_error "Failed to create test zip file"
        cd - > /dev/null
        exit 1
    fi
}

# Test 1: Check dependencies
test_dependencies() {
    log_info "Test 1: Checking dependencies..."
    
    # Check for curl
    if command -v curl &> /dev/null; then
        log_test_pass "curl is available"
    else
        log_test_fail "curl not found (required for API testing)"
    fi
    
    # Check for zip
    if command -v zip &> /dev/null; then
        log_test_pass "zip utility is available"
    else
        log_test_fail "zip utility not found"
    fi
    
    # Check for Docker (if service management is requested)
    if [[ "$START_SERVICE" == true || "$STOP_SERVICE" == true ]]; then
        if command -v docker &> /dev/null; then
            log_test_pass "Docker is available"
        else
            log_test_fail "Docker not found (required for service management)"
        fi
    fi
}

# Test 2: API Health Check
test_api_health() {
    log_info "Test 2: API Health Check..."
    
    local health_url="http://$API_HOST:$API_PORT/health"
    verbose_log "Testing health endpoint: $health_url"
    
    if curl -f -s "$health_url" > /dev/null 2>&1; then
        log_test_pass "API health endpoint is accessible"
        
        # Check health response content
        local health_response
        health_response=$(curl -s "$health_url")
        if echo "$health_response" | grep -q '"status".*"healthy"'; then
            log_test_pass "API reports healthy status"
        else
            log_test_fail "API health status is not healthy"
        fi
        
        verbose_log "Health response: $health_response"
    else
        log_test_fail "API health endpoint is not accessible"
        log_error "Make sure the API service is running on $API_HOST:$API_PORT"
    fi
}

# Test 3: File Upload and Conversion
test_file_conversion() {
    log_info "Test 3: File Upload and Conversion..."
    
    local convert_url="http://$API_HOST:$API_PORT/convert"
    local test_zip
    test_zip=$(create_test_zip)
    local output_epub="$TEST_OUTPUT_DIR/test-output.epub"
    
    verbose_log "Testing conversion endpoint: $convert_url"
    verbose_log "Using test zip: $test_zip"
    
    # Test file upload and conversion
    if curl -f -s -X POST -F "file=@$test_zip" "$convert_url" -o "$output_epub"; then
        log_test_pass "File upload and conversion successful"
        
        # Check if output file exists and has reasonable size
        if [[ -f "$output_epub" ]]; then
            local file_size
            file_size=$(stat -f%z "$output_epub" 2>/dev/null || stat -c%s "$output_epub" 2>/dev/null)
            
            if [[ $file_size -gt 1000 ]]; then
                log_test_pass "Generated EPUB has reasonable size ($file_size bytes)"
            else
                log_test_fail "Generated EPUB is too small ($file_size bytes)"
            fi
        else
            log_test_fail "No EPUB output file was created"
        fi
    else
        log_test_fail "File upload and conversion failed"
    fi
}

# Test 4: EPUB Content Validation
test_epub_validation() {
    log_info "Test 4: EPUB Content Validation..."
    
    local output_epub="$TEST_OUTPUT_DIR/test-output.epub"
    
    if [[ ! -f "$output_epub" ]]; then
        log_test_fail "No EPUB file to validate"
        return
    fi
    
    # Check file type
    if command -v file &> /dev/null; then
        local file_type
        file_type=$(file "$output_epub")
        if [[ "$file_type" == *"EPUB"* ]] || [[ "$file_type" == *"Zip archive"* ]]; then
            log_test_pass "EPUB file has correct format"
        else
            log_test_fail "EPUB file format unrecognized ($file_type)"
        fi
    fi
    
    # Test with Calibre if available
    if command -v ebook-meta &> /dev/null; then
        local metadata_output
        if metadata_output=$(ebook-meta "$output_epub" 2>/dev/null); then
            log_test_pass "EPUB metadata is readable"
            
            if echo "$metadata_output" | grep -q "Hello World"; then
                log_test_pass "EPUB contains expected metadata"
            else
                log_test_fail "EPUB missing expected metadata"
            fi
            
            verbose_log "EPUB metadata:"
            if [[ "$VERBOSE" == true ]]; then
                echo "$metadata_output" | head -10
            fi
        else
            log_test_fail "Cannot read EPUB metadata"
        fi
        
        # Test conversion back to HTML
        local test_html="$TEST_OUTPUT_DIR/validation-output.html"
        if ebook-convert "$output_epub" "$test_html" &> /dev/null; then
            log_test_pass "EPUB is convertible (valid format)"
            
            if grep -q "API Testing in Progress" "$test_html"; then
                log_test_pass "Converted content contains expected text"
            else
                log_test_fail "Converted content missing expected text"
            fi
        else
            log_test_fail "EPUB conversion failed (invalid format)"
        fi
    else
        log_warning "Calibre not available for EPUB validation"
    fi
}

# Test 5: Error Handling
test_error_handling() {
    log_info "Test 5: Error Handling..."
    
    local convert_url="http://$API_HOST:$API_PORT/convert"
    
    # Test 1: No file upload
    local response_code
    response_code=$(curl -s -o /dev/null -w "%{http_code}" -X POST "$convert_url")
    if [[ "$response_code" == "400" ]]; then
        log_test_pass "API correctly rejects requests without files"
    else
        log_test_fail "API should return 400 for requests without files (got $response_code)"
    fi
    
    # Test 2: Invalid file type
    local test_txt="$TEST_OUTPUT_DIR/test.txt"
    echo "This is not a zip file" > "$test_txt"
    
    response_code=$(curl -s -o /dev/null -w "%{http_code}" -X POST -F "file=@$test_txt" "$convert_url")
    if [[ "$response_code" == "400" ]]; then
        log_test_pass "API correctly rejects non-zip files"
    else
        log_test_fail "API should return 400 for non-zip files (got $response_code)"
    fi
    
    # Test 3: Invalid zip content
    local empty_zip="$TEST_OUTPUT_DIR/empty.zip"
    touch "$empty_zip"
    zip "$empty_zip" < /dev/null > /dev/null 2>&1 || true
    
    response_code=$(curl -s -o /dev/null -w "%{http_code}" -X POST -F "file=@$empty_zip" "$convert_url")
    if [[ "$response_code" == "400" || "$response_code" == "500" ]]; then
        log_test_pass "API correctly rejects invalid zip content"
    else
        log_test_fail "API should reject invalid zip content (got $response_code)"
    fi
}

# Show test results
show_test_results() {
    echo
    echo "=========================================="
    echo "          API TEST RESULTS"
    echo "=========================================="
    echo
    echo "API Endpoint: http://$API_HOST:$API_PORT"
    echo "Total tests: $TESTS_TOTAL"
    echo -e "Passed: ${GREEN}$TESTS_PASSED${NC}"
    echo -e "Failed: ${RED}$TESTS_FAILED${NC}"
    echo
    
    if [[ $TESTS_FAILED -eq 0 ]]; then
        log_success "All API tests passed! 🎉"
        echo
        echo "Your EPUB newspaper generator API is working correctly."
        echo "The service is ready for integration with n8n workflows."
    else
        log_error "Some tests failed. Please review the output above."
        echo
        echo "Common issues and solutions:"
        echo "- API not accessible: Start the service with ./scripts/run.sh"
        echo "- Connection refused: Check if the service is running on the correct port"
        echo "- File upload fails: Verify curl is installed and zip files are valid"
        echo "- Conversion errors: Check Docker logs with 'docker logs epub-newspaper-api-service'"
    fi
    
    echo
    echo "For more information:"
    echo "- Check the README.md file"
    echo "- View API logs: docker logs epub-newspaper-api-service"
    echo "- Test manually: curl -X POST -F 'file=@your-files.zip' http://$API_HOST:$API_PORT/convert -o output.epub"
}

# Main execution
main() {
    log_info "Starting EPUB Newspaper Generator API test suite..."
    echo "API Host: $API_HOST"
    echo "API Port: $API_PORT"
    echo "Test output directory: $TEST_OUTPUT_DIR"
    echo
    
    clean_test_outputs
    start_api_service
    test_dependencies
    test_api_health
    test_file_conversion
    test_epub_validation
    test_error_handling
    stop_api_service
    show_test_results
    
    # Exit with failure if any tests failed
    if [[ $TESTS_FAILED -gt 0 ]]; then
        exit 1
    fi
}

# Error handling
trap 'log_error "Test script failed on line $LINENO"' ERR

# Cleanup on exit
cleanup_on_exit() {
    if [[ "$STOP_SERVICE" == true ]]; then
        stop_api_service
    fi
}
trap cleanup_on_exit EXIT

# Run main function
main "$@"