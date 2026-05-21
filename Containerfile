FROM registry.redhat.io/openshift4/ose-must-gather:latest

# Copy collection scripts
COPY collection-scripts/ /usr/bin/

# Ensure scripts are executable
RUN chmod +x /usr/bin/gather

ENTRYPOINT ["/usr/bin/gather"]
