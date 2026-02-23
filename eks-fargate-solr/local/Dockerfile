FROM solr:9.4

# Ensure we run as root for package installation
USER root

# Install additional tools for development/testing
RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    jq \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

# Create health check script
RUN mkdir -p /opt/solr/scripts
COPY health-check.sh /opt/solr/scripts/health-check.sh
RUN chmod +x /opt/solr/scripts/health-check.sh

# Create data directory with proper permissions
RUN mkdir -p /var/solr/data && chown -R 8983:8983 /var/solr /opt/solr/scripts

# Switch back to solr user (non-root)
USER 8983

# Expose port
EXPOSE 8983

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=15s --retries=3 \
    CMD /opt/solr/scripts/health-check.sh

# Start Solr in Cloud mode
CMD ["solr", "start", "-f", "-c", "-p", "8983"]
