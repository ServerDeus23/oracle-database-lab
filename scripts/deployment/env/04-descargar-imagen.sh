#!/usr/bin/env bash
source scripts/deployment/env/00-config.sh
docker pull "$IMG"
docker images --digests container-registry.oracle.com/database/free
