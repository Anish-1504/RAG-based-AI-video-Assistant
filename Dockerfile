# ========================================================
# Production Dockerfile for AI Video Assistant
# Lightweight, secure non-root container image
# ========================================================

FROM python:3.11-slim

# Avoid writing .pyc files and enable unbuffered output for live logs
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PORT=8080

# Set working directory inside container
WORKDIR /app

# Create a non-privileged system user for container security
RUN groupadd -r appuser && useradd -r -g appuser -d /app -s /sbin/nologin appuser

# Install dependencies if requirements.txt has entries
COPY requirements.txt ./
RUN pip install --no-cache-dir --upgrade pip && \
    if grep -q -v '^[[:space:]]*#' requirements.txt && [ -s requirements.txt ]; then \
        pip install --no-cache-dir -r requirements.txt; \
    fi

# Copy application assets and data
COPY app.py ./
COPY output.json ./
COPY static/ ./static/
COPY data/ ./data/

# Set correct ownership for application directory
RUN chown -R appuser:appuser /app

# Switch to non-root user
USER appuser

# Expose web service port
EXPOSE 8080

# Healthcheck to verify the web server is healthy
HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:' + str(__import__('os').getenv('PORT', '8080')) + '/api/health')" || exit 1

# Start server
CMD ["python", "app.py"]
