#!/usr/bin/env bash
# Sube el dataset Industrial_and_Scientific (5core rating-only) a S3. Ejecutar en CloudShell.
set -euo pipefail

CUENTA=$(aws sts get-caller-identity --query Account --output text)
BUCKET="${BUCKET:-ep3-equipo1-$CUENTA}"
PREFIJO=datos/amazon-industrial
ARCHIVO="${ARCHIVO:-Industrial_and_Scientific.csv}"
# Archivo 5core rating-only (Amazon Reviews 2023, categoría Industrial_and_Scientific).
URL="${URL:-https://huggingface.co/datasets/McAuley-Lab/Amazon-Reviews-2023/resolve/main/benchmark/5core/rating_only/Industrial_and_Scientific.csv}"
# Alternativa: subir el archivo a CloudShell con Actions > Upload file (queda en $HOME).
LOCAL="${LOCAL:-$HOME/$ARCHIVO}"

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

# El bucket no existe en una cuenta nueva: crearlo antes de subir.
if ! aws s3api head-bucket --bucket "$BUCKET" 2>/dev/null; then
  echo "--- creando bucket s3://$BUCKET"
  aws s3api create-bucket --bucket "$BUCKET" --region us-east-1 >/dev/null
fi

if [[ -n "$URL" ]]; then
  curl -fL --retry 3 -o "$TMP/$ARCHIVO" "$URL"
  ORIGEN="$TMP/$ARCHIVO"
elif [[ -f "$LOCAL" ]]; then
  ORIGEN="$LOCAL"
else
  echo "ERROR: define URL (TODO) o sube $ARCHIVO a CloudShell ($LOCAL)" >&2
  exit 1
fi

aws s3 cp "$ORIGEN" "s3://$BUCKET/$PREFIJO/$ARCHIVO"

# Punto de control: el archivo debe aparecer con su tamaño
aws s3 ls "s3://$BUCKET/$PREFIJO/"
