# EPUB Newspaper Generator API Service - Debian Slim Optimized
# Alternative approach using Python slim base image

FROM python:3.11-slim

# Avoid interactive prompts during package installation
ENV DEBIAN_FRONTEND=noninteractive

# Install only essential packages and clean up in same layer
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        calibre \
        wget \
        && apt-get clean \
        && rm -rf /var/lib/apt/lists/* \
        && rm -rf /tmp/* \
        && rm -rf /var/tmp/*

# Create working directory structure
WORKDIR /app
RUN mkdir -p /app/src \
    /app/output \
    /app/scripts \
    /app/templates \
    /app/temp

# Copy and install Python requirements
COPY requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt && \
    rm requirements.txt

# Copy application files
COPY src/ ./src/
COPY scripts/ ./scripts/
COPY templates/ ./templates/
COPY app.py ./

# Make scripts executable (if they exist)
RUN chmod +x ./scripts/*.sh 2>/dev/null || true

# Set environment variables
ENV KINDLE_OUTPUT_DIR="/app/output"
ENV KINDLE_SRC_DIR="/app/src" 
ENV KINDLE_TEMP_DIR="/app/temp"
ENV FLASK_APP=app.py
ENV HOST=0.0.0.0
ENV PORT=5000

# Create non-root user for security
RUN useradd --create-home --shell /bin/bash appuser && \
    chown -R appuser:appuser /app

USER appuser

# Expose the port
EXPOSE 5000

# Health check
HEALTHCHECK --interval=30s --timeout=30s --start-period=5s --retries=3 \
    CMD wget --no-verbose --tries=1 --spider http://localhost:5000/health || exit 1

# Default command
CMD ["python3", "app.py"]