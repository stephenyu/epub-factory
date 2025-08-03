#!/usr/bin/env python3
"""
EPUB Newspaper Generator API Service
A Flask API that accepts zip files containing HTML/CSS and converts them to EPUB format.
"""

import os
import shutil
import tempfile
import zipfile
from datetime import datetime
from pathlib import Path
import subprocess
import logging
from typing import Optional, Tuple

from flask import Flask, request, jsonify, send_file
from werkzeug.utils import secure_filename
from werkzeug.exceptions import BadRequest, InternalServerError

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

app = Flask(__name__)
app.config['MAX_CONTENT_LENGTH'] = 50 * 1024 * 1024  # 50MB max file size

# Constants
ALLOWED_EXTENSIONS = {'zip'}
REQUIRED_FILES = {'newspaper.html', 'newspaper.css'}


class ConversionError(Exception):
    """Custom exception for conversion errors"""
    pass


def allowed_file(filename: str) -> bool:
    """Check if uploaded file has allowed extension"""
    return '.' in filename and \
           filename.rsplit('.', 1)[1].lower() in ALLOWED_EXTENSIONS


def validate_zip_contents(zip_path: str) -> bool:
    """Validate that zip contains required files"""
    try:
        with zipfile.ZipFile(zip_path, 'r') as zip_ref:
            file_list = set(zip_ref.namelist())
            # Check if required files exist (can be in subdirectories)
            has_html = any(f.endswith('newspaper.html') for f in file_list)
            has_css = any(f.endswith('newspaper.css') for f in file_list)
            return has_html and has_css
    except zipfile.BadZipFile:
        return False


def extract_zip_files(zip_path: str, extract_dir: str) -> Tuple[str, str]:
    """Extract zip file and return paths to HTML and CSS files"""
    try:
        with zipfile.ZipFile(zip_path, 'r') as zip_ref:
            zip_ref.extractall(extract_dir)
        
        # Find the HTML and CSS files
        html_file = None
        css_file = None
        
        for root, dirs, files in os.walk(extract_dir):
            for file in files:
                if file == 'newspaper.html':
                    html_file = os.path.join(root, file)
                elif file == 'newspaper.css':
                    css_file = os.path.join(root, file)
        
        if not html_file or not css_file:
            raise ConversionError("Required files not found in zip")
        
        return html_file, css_file
        
    except zipfile.BadZipFile as e:
        raise ConversionError(f"Invalid zip file: {str(e)}")
    except Exception as e:
        raise ConversionError(f"Error extracting zip: {str(e)}")


def process_html_css(html_file: str, css_file: str, temp_dir: str) -> str:
    """Process HTML/CSS files and return path to processed HTML"""
    try:
        # Read CSS content
        with open(css_file, 'r', encoding='utf-8') as f:
            css_content = f.read()
        
        # Read HTML content
        with open(html_file, 'r', encoding='utf-8') as f:
            html_content = f.read()
        
        # Create processed HTML file
        processed_html = os.path.join(temp_dir, 'processed_newspaper.html')
        current_date = datetime.now()
        
        # Create HTML with embedded CSS and proper metadata
        html_template = f"""<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    
    <!-- Periodical-specific metadata -->
    <meta name="author" content="Hello World News">
    <meta name="title" content="Hello World Daily">
    <meta name="publisher" content="Hello World Publishing">
    <meta name="subject" content="newspaper">
    <meta name="date" content="{current_date.strftime('%Y-%m-%d')}">
    <meta name="language" content="en">
    <meta name="rights" content="Copyright {current_date.year} Hello World Publishing">
    
    <!-- EPUB-specific metadata -->
    <meta name="DC.type" content="Text">
    <meta name="DC.format" content="application/epub+zip">
    <meta name="DC.date" content="{current_date.strftime('%Y-%m-%d')}">
    
    <title>Hello World Daily - {current_date.strftime('%B %d, %Y')}</title>
    <style>
{css_content}
    </style>
</head>
"""

        # Extract body content from original HTML
        body_start = html_content.find('<body>')
        body_end = html_content.find('</body>') + 7  # Include </body>
        
        if body_start == -1 or body_end == 6:  # body_end would be 6 if </body> not found
            raise ConversionError("Invalid HTML structure - missing body tags")
        
        body_content = html_content[body_start:body_end]
        
        # Combine everything
        processed_content = html_template + body_content + "\n</html>"
        
        with open(processed_html, 'w', encoding='utf-8') as f:
            f.write(processed_content)
        
        logger.info(f"Processed HTML file created: {processed_html}")
        return processed_html
        
    except Exception as e:
        raise ConversionError(f"Error processing HTML/CSS: {str(e)}")


def convert_to_epub(input_html: str, output_dir: str, output_name: str = "HelloWorldDaily") -> str:
    """Convert HTML to EPUB using Calibre"""
    try:
        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        output_file = os.path.join(output_dir, f"{output_name}_{timestamp}.epub")
        current_date = datetime.now()
        
        # Calibre conversion command
        convert_cmd = [
            'ebook-convert',
            input_html,
            output_file,
            '--output-profile', 'tablet',
            '--keep-ligatures',
            '--publisher', 'Hello World Publishing',
            '--authors', 'Hello World News Team',
            '--title', f"Hello World Daily - {current_date.strftime('%B %d, %Y')}",
            '--series', 'Hello World Daily',
            '--language', 'en',
            '--pubdate', current_date.strftime('%Y-%m-%d'),
            '--timestamp', current_date.strftime('%Y-%m-%d'),
            '--margin-left', '20',
            '--margin-right', '20',
            '--margin-top', '20',
            '--margin-bottom', '20',
            '--base-font-size', '12',
            '--font-size-mapping', '6,8,10,12,14,16,18,20',
            '--linearize-tables',
            '--smarten-punctuation',
            '--insert-blank-line',
            '--remove-paragraph-spacing',
            '--epub-version', '3'
        ]
        
        logger.info(f"Running conversion: {' '.join(convert_cmd)}")
        
        # Execute conversion
        result = subprocess.run(
            convert_cmd,
            capture_output=True,
            text=True,
            check=True
        )
        
        if result.returncode == 0:
            logger.info(f"Conversion completed successfully: {output_file}")
            
            # Validate output file
            if os.path.exists(output_file):
                file_size = os.path.getsize(output_file)
                logger.info(f"Output file size: {file_size} bytes")
                
                if file_size > 1000:
                    return output_file
                else:
                    raise ConversionError(f"EPUB file too small ({file_size} bytes)")
            else:
                raise ConversionError("Output file was not created")
        else:
            raise ConversionError(f"Conversion failed with return code {result.returncode}")
            
    except subprocess.CalledProcessError as e:
        error_msg = f"Calibre conversion failed: {e.stderr if e.stderr else str(e)}"
        logger.error(error_msg)
        raise ConversionError(error_msg)
    except Exception as e:
        raise ConversionError(f"Conversion error: {str(e)}")


@app.route('/health', methods=['GET'])
def health_check():
    """Health check endpoint"""
    try:
        # Check if Calibre is available
        result = subprocess.run(['ebook-convert', '--version'], 
                              capture_output=True, text=True, check=True)
        calibre_version = result.stdout.strip()
        
        return jsonify({
            'status': 'healthy',
            'service': 'EPUB Newspaper Generator API',
            'calibre_version': calibre_version,
            'timestamp': datetime.now().isoformat()
        })
    except subprocess.CalledProcessError:
        return jsonify({
            'status': 'unhealthy',
            'error': 'Calibre not available'
        }), 500


@app.route('/convert', methods=['POST'])
def convert_newspaper():
    """Convert uploaded zip file to EPUB format"""
    temp_dir = None
    
    try:
        # Check if file is present
        if 'file' not in request.files:
            raise BadRequest('No file provided')
        
        file = request.files['file']
        
        if file.filename == '':
            raise BadRequest('No file selected')
        
        if not file or not allowed_file(file.filename):
            raise BadRequest('Invalid file type. Only ZIP files are allowed.')
        
        # Create temporary directory
        temp_dir = tempfile.mkdtemp(prefix='epub_convert_')
        logger.info(f"Created temporary directory: {temp_dir}")
        
        # Save uploaded file
        filename = secure_filename(file.filename)
        zip_path = os.path.join(temp_dir, filename)
        file.save(zip_path)
        
        # Validate zip contents
        if not validate_zip_contents(zip_path):
            raise BadRequest('Zip file must contain newspaper.html and newspaper.css')
        
        # Extract zip files
        extract_dir = os.path.join(temp_dir, 'extracted')
        os.makedirs(extract_dir)
        html_file, css_file = extract_zip_files(zip_path, extract_dir)
        
        # Process HTML/CSS
        processed_html = process_html_css(html_file, css_file, temp_dir)
        
        # Convert to EPUB
        output_dir = os.path.join(temp_dir, 'output')
        os.makedirs(output_dir)
        epub_file = convert_to_epub(processed_html, output_dir)
        
        # Return EPUB file
        return send_file(
            epub_file,
            as_attachment=True,
            download_name=os.path.basename(epub_file),
            mimetype='application/epub+zip'
        )
        
    except BadRequest as e:
        logger.warning(f"Bad request: {str(e)}")
        return jsonify({'error': str(e)}), 400
    except ConversionError as e:
        logger.error(f"Conversion error: {str(e)}")
        return jsonify({'error': f"Conversion failed: {str(e)}"}), 500
    except Exception as e:
        logger.error(f"Unexpected error: {str(e)}")
        return jsonify({'error': f"Internal server error: {str(e)}"}), 500
    finally:
        # Clean up temporary directory
        if temp_dir and os.path.exists(temp_dir):
            try:
                shutil.rmtree(temp_dir)
                logger.info(f"Cleaned up temporary directory: {temp_dir}")
            except Exception as e:
                logger.warning(f"Failed to clean up temp directory {temp_dir}: {str(e)}")


@app.errorhandler(413)
def too_large(e):
    """Handle file too large error"""
    return jsonify({'error': 'File too large. Maximum size is 50MB.'}), 413


@app.errorhandler(500)
def internal_error(e):
    """Handle internal server errors"""
    logger.error(f"Internal server error: {str(e)}")
    return jsonify({'error': 'Internal server error'}), 500


if __name__ == '__main__':
    # Check dependencies on startup
    try:
        subprocess.run(['ebook-convert', '--version'], 
                      capture_output=True, check=True)
        logger.info("Calibre dependency check passed")
    except subprocess.CalledProcessError:
        logger.error("Calibre (ebook-convert) not found. Please install Calibre.")
        exit(1)
    
    # Start the Flask application
    port = int(os.environ.get('PORT', 5000))
    host = os.environ.get('HOST', '0.0.0.0')
    
    logger.info(f"Starting EPUB Newspaper Generator API on {host}:{port}")
    app.run(host=host, port=port, debug=False)