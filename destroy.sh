#!/bin/bash

echo "=== Destroying Healthcare Demo Infrastructure ==="

terraform destroy -auto-approve

echo "=== DESTRUCTION COMPLETE ==="