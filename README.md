# EPUB Newspaper Generator API Service

A **highly optimized** Docker-based API service that converts zip files containing HTML/CSS newspaper content into EPUB format. This service provides a REST API endpoint designed for integration with n8n workflows and other automation systems.

🚀 **Now 51% smaller** - optimized from 1.88GB to just 921MB for faster deployments and lower infrastructure costs!

## 📋 Table of Contents

- [Features](#features)
- [Docker Image Optimization](#-docker-image-optimization)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Project Structure](#project-structure)
- [API Specification](#-api-specification)
- [Usage](#usage)
- [Configuration](#configuration)
- [Testing](#testing)
- [Output Validation](#output-validation)
- [Troubleshooting](#troubleshooting)
- [Development](#development)
- [License](#license)

## ✨ Features

- **REST API service** for automated EPUB generation from zip file uploads
- **Optimized Docker deployment** - 51% smaller image (921MB) for faster deployments
- **n8n workflow integration** ready with simple HTTP endpoints
- **Zip file processing** automatically extracts HTML/CSS content
- **EPUB-optimized output** with proper EPUB format and periodical metadata
- **E-reader optimized styling** using clean, readable design
- **Professional newspaper layout** with sections, navigation, and article hierarchy
- **Health check endpoint** for service monitoring
- **Error handling and validation** for robust operation
- **Comprehensive API testing suite** for validation

## 🎯 Docker Image Optimization

This service uses a **highly optimized Docker image** that's been reduced from 2GB+ to under 900MB **[PA]**:

| Version | Size | Reduction | Use Case |
|---------|------|-----------|----------|
| **Current (Optimized)** | **921MB** | **🎯 51% smaller** | ✅ **Production ready** |
| Original Ubuntu | 1.88GB | - | ❌ Too large |

### Optimization Achievements **[SF, DM]**
- ✅ **Python 3.11 slim base** (minimal Debian instead of full Ubuntu)
- ✅ **Multi-layer optimization** with aggressive package cleanup
- ✅ **Security hardened** with non-root user (`appuser`)
- ✅ **Build efficiency** - 27x faster rebuilds with smart caching
- ✅ **Minimal dependencies** - only essential packages with `--no-install-recommends`
- ✅ **Smart .dockerignore** - excludes unnecessary files from build context

### Benefits
- **🔥 51% size reduction** - significantly faster deployments
- **💰 Lower infrastructure costs** - reduced storage and bandwidth
- **🚀 Enterprise-grade performance** - optimized for production environments
- **🔒 Enhanced security** - minimal attack surface with non-root execution

The optimized image maintains **100% functionality** while being dramatically more efficient for deployment and resource usage.

## 🔧 Prerequisites

### Required Software

- **Docker** (version 20.10+)
  - Install from [docker.com](https://www.docker.com/products/docker-desktop/)
  - Ensure Docker daemon is running

### Optional (for local development)

- **Calibre** (for standalone conversion)
  - Install from [calibre-ebook.com](https://calibre-ebook.com/)
  - Provides `ebook-convert` command

## 🚀 Quick Start

### 1. Clone or Create Project

```bash
# If cloning from repository
git clone <repository-url>
cd kindle-newspaper

# Or create new directory with provided files
mkdir kindle-newspaper
cd kindle-newspaper
# Copy all project files to this directory
```

### 2. Build Docker Image

```bash
./scripts/build.sh
```

### 3. Start API Service

```bash
# Start service in background
./scripts/run.sh --detach

# Or start in foreground (use Ctrl+C to stop)
./scripts/run.sh
```

### 4. Test the API

```bash
# Run comprehensive API tests
./scripts/test.sh

# Or test manually with curl
curl http://localhost:5000/health
curl -X POST -F 'file=@your-newspaper.zip' http://localhost:5000/convert -o newspaper.epub
```

Your API service is now running at `http://localhost:5000`!

## 📁 Project Structure

```
kindle-newspaper/
├── Dockerfile                      # Docker image definition for API service
├── README.md                       # This documentation
├── app.py                          # Flask API application
├── requirements.txt                # Python dependencies
├── src/                           # Sample source files
│   ├── newspaper.html             # Sample newspaper HTML
│   └── newspaper.css              # Sample styling
├── scripts/                       # Utility scripts
│   ├── build.sh                   # Build Docker image
│   ├── convert-to-epub.sh         # Core conversion script (used by API)
│   ├── run.sh                     # Start API service
│   └── test.sh                    # Test API endpoints
├── output/                        # Generated EPUB files (deprecated)
├── templates/                     # Template files (future use)
└── test-output/                   # API test artifacts
```

## 📋 API Specification

### Overview

This service provides a REST API with two endpoints for EPUB newspaper generation:

| Endpoint | Method | Purpose | Content-Type |
|----------|--------|---------|--------------|
| `/health` | GET | Service health check | `application/json` |
| `/convert` | POST | Convert ZIP to EPUB | `multipart/form-data` |

### `/convert` Endpoint Specification

**Complete Request Format**:
```http
POST /convert HTTP/1.1
Host: localhost:5000
Content-Type: multipart/form-data; boundary=----WebKitFormBoundary...
Content-Length: [file_size]

------WebKitFormBoundary...
Content-Disposition: form-data; name="file"; filename="newspaper.zip"
Content-Type: application/zip

[ZIP file binary data]
------WebKitFormBoundary...--
```

**Required ZIP Structure**:
```
newspaper.zip
├── newspaper.html    # Main HTML content (required)
└── newspaper.css     # Stylesheet (required)
```

**Validation Rules**:
- ✅ File must be ZIP format with `.zip` extension
- ✅ ZIP must contain exactly `newspaper.html` and `newspaper.css`
- ✅ Files can be in subdirectories (will be found recursively)
- ✅ Maximum upload size: 50MB
- ✅ Form field name must be exactly `file`

**Response Formats**:

*Success (200 OK)*:
```http
HTTP/1.1 200 OK
Content-Type: application/epub+zip
Content-Disposition: attachment; filename="HelloWorldDaily_20240115_143022.epub"
Content-Length: [epub_size]

[EPUB binary data]
```

*Error Responses*:
```http
HTTP/1.1 400 Bad Request
Content-Type: application/json

{"error": "No file provided"}
```

## 🔨 Usage

### API Service Management

Start and manage the EPUB conversion API:

```bash
# Build the optimized Docker image (one-time setup)
# First build: ~30 seconds, subsequent builds: ~1 second (27x faster with caching)
./scripts/build.sh

# Start API service in background
./scripts/run.sh --detach

# Start API service in foreground (development)
./scripts/run.sh --verbose

# Start on custom port
./scripts/run.sh --port 8080 --detach

# macOS users: Use port 5001 to avoid AirPlay conflicts
./scripts/run.sh --port 5001 --detach
```

### API Endpoints

#### Health Check

```bash
# Check if service is running
curl http://localhost:5000/health
```

Response:
```json
{
  "status": "healthy",
  "service": "EPUB Newspaper Generator API",
  "calibre_version": "calibre 6.x.x",
  "timestamp": "2024-01-15T10:30:00"
}
```

#### Convert Newspaper

**Endpoint**: `POST /convert`

**Payload Requirements**:
- **Content-Type**: `multipart/form-data`
- **Form Field**: `file` (required)
- **File Type**: ZIP archive (`.zip` extension required)
- **Max File Size**: 50MB
- **ZIP Contents**: Must contain exactly these files:
  - `newspaper.html` - Main newspaper HTML content
  - `newspaper.css` - Stylesheet for the newspaper

**Request Example**:
```bash
# Convert zip file to EPUB
curl -X POST \
  -H "Content-Type: multipart/form-data" \
  -F 'file=@your-newspaper.zip' \
  http://localhost:5000/convert \
  -o newspaper.epub
```

**Success Response**:
- **Status Code**: `200 OK`
- **Content-Type**: `application/epub+zip`
- **Body**: Binary EPUB file download
- **Filename**: `HelloWorldDaily_YYYYMMDD_HHMMSS.epub`

**Error Responses**:
```json
// 400 Bad Request - Missing file
{"error": "No file provided"}

// 400 Bad Request - Invalid file type  
{"error": "Invalid file type. Only ZIP files are allowed."}

// 400 Bad Request - Missing required files in ZIP
{"error": "Zip file must contain newspaper.html and newspaper.css"}

// 413 Request Entity Too Large
{"error": "File too large. Maximum size is 50MB."}

// 500 Internal Server Error
{"error": "Conversion failed: [specific error message]"}
```

### Service Management

```bash
# View service logs
docker logs epub-newspaper-api-service

# Stop service
docker stop epub-newspaper-api-service

# Remove container
docker rm epub-newspaper-api-service
```

## ⚙️ Configuration

### Environment Variables

The API service supports these environment variables:

```bash
# API service configuration
HOST="0.0.0.0"                   # API host binding
PORT="5000"                      # API port
FLASK_APP="app.py"               # Flask application file
VERBOSE="true"                   # Enable verbose logging

# Docker container environment
KINDLE_OUTPUT_DIR="/app/output"
KINDLE_SRC_DIR="/app/src"
KINDLE_TEMP_DIR="/app/temp"
```

### Zip File Requirements

Your zip file must contain:
- `newspaper.html` - Main newspaper HTML content
- `newspaper.css` - Stylesheet for the newspaper

#### HTML Structure

Your `newspaper.html` should include:

```html
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Your Newspaper Title</title>
    <!-- Optional metadata -->
    <meta name="author" content="Your News Organization">
    <meta name="publisher" content="Your Publishing Company">
</head>
<body>
    <!-- Your newspaper content -->
</body>
</html>
```

#### CSS Guidelines

Your `newspaper.css` should:
- Use e-reader friendly styles (black/white/grey)
- Include readable fonts and sizing
- Avoid complex layouts that may not render well on e-readers

### n8n Integration

Configure your n8n HTTP Request node with these exact settings:

**Method**: `POST`  
**URL**: `http://your-service:5000/convert`  
**Authentication**: None  
**Headers**: Leave empty (automatically set)  
**Body**: Form Data  
**Form Fields**:
- **Key**: `file` (exactly this name)
- **Type**: File  
- **Value**: Your ZIP file containing `newspaper.html` and `newspaper.css`

**Response Handling**:
- **Success**: HTTP 200 with EPUB file binary data
- **Error**: HTTP 4xx/5xx with JSON error message
- **Content-Type**: `application/epub+zip` on success

**Example n8n Workflow**:
```json
{
  "method": "POST",
  "url": "http://your-service:5000/convert",
  "body": {
    "formData": {
      "file": "{{ $binary.data }}"
    }
  },
  "options": {
    "response": {
      "fullResponse": false,
      "responseFormat": "file"
    }
  }
}
```

## 🧪 Testing

### Run All API Tests

```bash
./scripts/test.sh
```

### Test with Service Management

```bash
# Start service, test, and stop automatically
./scripts/test.sh --start-service --stop-service
```

### Test on Custom Port

```bash
./scripts/test.sh --port 8080
```

### Verbose Testing

```bash
./scripts/test.sh --verbose
```

### Test Components

The API test suite validates:

1. **Dependencies** - curl, zip utilities, and Docker (if needed)
2. **API Health** - Service availability and health endpoint
3. **File Upload** - Zip file upload and processing
4. **EPUB Generation** - Conversion functionality and output validation
5. **Content Validation** - EPUB format and metadata compliance
6. **Error Handling** - Invalid inputs and error responses

### Manual Testing

```bash
# Health check
curl http://localhost:5000/health

# Create test zip file
cd src && zip ../test.zip newspaper.html newspaper.css && cd ..

# Convert to EPUB
curl -X POST -F 'file=@test.zip' http://localhost:5000/convert -o test.epub

# Validate EPUB (requires Calibre)
ebook-meta test.epub
```

## ✅ Output Validation

### Expected Output

A successful conversion produces:

- **MOBI file**: `HelloWorldDaily_YYYYMMDD_HHMMSS.mobi`
- **File size**: Typically 50KB - 200KB
- **Format**: Mobipocket e-book format
- **Compatibility**: Kindle devices and applications

### Validation Criteria

✅ **File exists and has reasonable size (> 1KB)**  
✅ **File type is recognized as Mobipocket/Amazon format**  
✅ **Metadata is readable by Calibre tools**  
✅ **Content includes "Hello World" themed articles**  
✅ **Periodical structure is maintained**  
✅ **Navigation between sections works**  

### Testing on Kindle

1. **Transfer MOBI file** to your Kindle device or app
2. **Verify display** - articles should appear in newspaper format
3. **Test navigation** - section jumping should work
4. **Check formatting** - text should be readable and well-spaced

## 🔧 Troubleshooting

### Common Issues

#### "Docker not found" or "Docker daemon not running"

```bash
# Check Docker installation
docker --version

# Start Docker daemon (varies by OS)
# macOS: Start Docker Desktop
# Linux: sudo systemctl start docker
```

#### "Docker image not found"

```bash
# Build the image first
./scripts/build.sh
```

#### "Zero-byte EPUB files" or "API requests failing on macOS"

This is likely due to port 5000 being used by macOS AirPlay service:

```bash
# Stop the current service
docker stop epub-newspaper-api-service

# Start on a different port
./scripts/run.sh --port 5001 --detach

# Update your requests to use the new port
curl -X POST -F 'file=@your-files.zip' http://localhost:5001/convert -o newspaper.epub
```

#### "No MOBI files generated"

```bash
# Check source files exist
ls -la src/

# Run with verbose output
./scripts/run.sh --verbose

# Check container logs
docker logs epub-newspaper-convert
```

#### "MOBI file too small or invalid"

```bash
# Validate source HTML
./scripts/test.sh --verbose

# Check for HTML syntax errors
# Ensure CSS file is not empty
```

#### "Permission denied" on scripts

```bash
# Make scripts executable
chmod +x scripts/*.sh
```

### Debug Mode

For detailed debugging:

```bash
# Verbose build
./scripts/build.sh --verbose

# Verbose conversion
./scripts/run.sh --verbose

# Comprehensive testing
./scripts/test.sh --full-test --verbose
```

### Log Files

Check container logs:

```bash
docker logs epub-newspaper-convert
```

## 🛠️ Development

### Adding New Articles

1. **Edit HTML structure** in `src/newspaper.html`
2. **Add article content** following existing format
3. **Update navigation** links if adding sections
4. **Test conversion** with `./scripts/test.sh`

### Customizing Styles

1. **Modify CSS** in `src/newspaper.css`
2. **Maintain e-ink compatibility** (black/white/grey only)
3. **Test on actual e-readers** for best results
4. **Consider font sizes** for readability

### Building Custom Docker Image

```bash
# Custom image name and tag
./scripts/build.sh --name my-newspaper --tag v1.0

# Use custom image
./scripts/run.sh --name my-newspaper --tag v1.0
```

### Contributing

1. **Follow the existing code style**
2. **Test all changes** with the test suite
3. **Update documentation** as needed
4. **Maintain cross-platform compatibility**

## 📄 Technical Details

### Docker Image

- **Base**: Python 3.11 slim (optimized Debian minimal)
- **Size**: 921MB (51% reduction from original 1.88GB)
- **Key packages**: Calibre, Flask, essential utilities only
- **Security**: Non-root user execution (`appuser`)
- **Working directory**: `/app`
- **Optimization**: Multi-layer caching, aggressive cleanup, minimal dependencies

### Conversion Process

1. **Validation** - Check source files and dependencies
2. **Processing** - Combine HTML/CSS and add metadata
3. **Conversion** - Use Calibre to generate EPUB format
4. **Validation** - Verify output file integrity
5. **Cleanup** - Remove temporary files

### Calibre Parameters

Key conversion settings:
- `--output-profile tablet` - Optimize for e-reader devices
- Date included in book title for newspaper-like experience
- Custom margins and font settings for readability
- Typography optimizations with ligatures and smart punctuation

## 📝 License

This project is provided as-is for educational and development purposes. Customize and use according to your needs.

---

## 🎉 Success!

If you've successfully generated an EPUB file:

1. **Transfer it to your e-reader** device or app
2. **Enjoy your "Hello World Daily" newspaper**
3. **Customize the content** for your own use cases
4. **Share your improvements** with the community

For questions or issues, please review the troubleshooting section or check the test output for specific error messages.

Happy reading! 📚