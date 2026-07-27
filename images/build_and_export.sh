#!/bin/bash
set -e

VERSION=${1:-1.0.0}
IMAGE_NAME="crispr-primer-design"

echo "=========================================="
echo "Building ${IMAGE_NAME} container"
echo "Version: ${VERSION}"
echo "=========================================="

# Check if we're in the correct directory
if [ ! -f "Dockerfile" ]; then
    echo "ERROR: Dockerfile not found in current directory"
    echo "Please run this script from: nf-crispr-primer-design/images/"
    exit 1
fi

if [ ! -d "crispr-primer-design" ]; then
    echo "ERROR: crispr-primer-design directory not found"
    echo "Build context is incomplete"
    exit 1
fi

echo ""
echo "Step 1: Building Docker image..."
docker build --build-arg VERSION=${VERSION} -t ${IMAGE_NAME}:${VERSION} .

echo ""
echo "Step 2: Testing container..."
docker run --rm ${IMAGE_NAME}:${VERSION} CRISPR_primer_design --version || {
    echo "ERROR: Container test failed"
    exit 1
}

echo ""
echo "Step 3: Exporting to tar archive..."
docker save ${IMAGE_NAME}:${VERSION} -o ${IMAGE_NAME}_${VERSION}.tar

echo ""
echo "=========================================="
echo "Build complete!"
echo "=========================================="
echo "Output file: ${IMAGE_NAME}_${VERSION}.tar"
echo "Size: $(du -h ${IMAGE_NAME}_${VERSION}.tar | cut -f1)"
echo ""
echo "To transfer to HPC:"
echo "  scp ${IMAGE_NAME}_${VERSION}.tar user@hpc:/path/to/containers/"
echo ""
echo "To convert to Singularity on HPC:"
echo "  singularity build ${IMAGE_NAME}_${VERSION}.sif docker-archive://${IMAGE_NAME}_${VERSION}.tar"
echo "=========================================="
