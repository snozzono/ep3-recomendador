#!/usr/bin/env bash
# Genera un gasto pequeño y controlado en el Learner Lab (para que Cost Explorer deje de mostrar 0).
# OJO: Cost Explorer tiene hasta 24 h de retraso. Lo que gastes hoy se ve mañana, no en el video de hoy.
#
# Uso: MINUTOS=15 bash 11_generar_costo.sh
#   MINUTOS = cuánto tiempo queda encendida la instancia (por defecto 15). Se apaga sola.
#
# Costo aproximado: t3.large on-demand us-east-1 = USD 0,0832/h
#   15 min -> ~USD 0,021 | 30 min -> ~USD 0,042 | 60 min -> ~USD 0,083
set -euo pipefail

REGION=us-east-1
MINUTOS="${MINUTOS:-15}"
TAG=ep3-costo

CUENTA=$(aws sts get-caller-identity --query Account --output text)

AMI=$(aws ssm get-parameters --region $REGION \
  --names /aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64 \
  --query 'Parameters[0].Value' --output text)

SEGUNDOS=$((MINUTOS * 60))
UD=$(cat <<EOF
#!/bin/bash
echo "ep3-costo: encendida \$(date -u)" > /tmp/costo.log
sleep $SEGUNDOS
echo "ep3-costo: apagando \$(date -u)" >> /tmp/costo.log
shutdown -h now
EOF
)

echo "--- lanzando t3.large por $MINUTOS min (se apaga sola)"
ID=$(aws ec2 run-instances --region $REGION \
  --image-id "$AMI" \
  --instance-type t3.large \
  --iam-instance-profile Name=LabInstanceProfile \
  --instance-initiated-shutdown-behavior terminate \
  --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=$TAG}]" \
  --user-data "$UD" \
  --query 'Instances[0].InstanceId' --output text)

echo "INSTANCE_ID=$ID"
echo "Costo estimado: USD $(python3 -c "print(round(0.0832*$MINUTOS/60,4))")"
echo
echo "Punto de control (opcional):"
echo "  aws ec2 describe-instances --instance-ids $ID --query 'Reservations[0].Instances[0].State.Name' --output text"
echo
echo "La instancia se termina sola a los $MINUTOS min. Si algo falla, borrarla a mano:"
echo "  aws ec2 terminate-instances --instance-ids $ID"
