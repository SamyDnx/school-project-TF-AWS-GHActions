#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# Script d'amorçage : création des buckets S3 de l'état Terraform.
#
# Les buckets servant de backend ne peuvent pas être gérés par le projet
# Terraform qui les utilise : ils doivent exister avant le premier
# `terraform init`. C'est la seule création de ressource faite hors Terraform.
#
# Pour chaque environnement (dev, staging, prod), le script :
#   1. crée le bucket <prefixe>-<env> en us-east-1 (s'il n'existe pas) ;
#   2. bloque tout accès public ;
#   3. active le versioning (historique / restauration des états) ;
#   4. active le chiffrement côté serveur par défaut (SSE-S3, AES256) ;
#   5. impose HTTPS via une bucket policy (refus des requêtes non TLS).
#
# Idempotent : peut être relancé sans erreur.
# Usage : ./scripts/create_bucket.sh [préfixe]   (défaut : heh-tfstate-samydnx)
#
# Note : les noms heh-tfstate-<env> de l'énoncé étant déjà pris globalement,
# les buckets sont nommés heh-tfstate-samydnx-<env> (S3 = espace de noms mondial).
# -----------------------------------------------------------------------------
set -euo pipefail

REGION="us-east-1"
PREFIX="${1:-heh-tfstate-samydnx}"
ENVIRONMENTS=(dev staging prod)

export AWS_PAGER=""

# Vérifie que les identifiants AWS sont valides avant toute action.
if ! aws sts get-caller-identity >/dev/null 2>&1; then
  echo "Erreur : identifiants AWS invalides ou expirés (relancer le Learner Lab)." >&2
  exit 1
fi

for env in "${ENVIRONMENTS[@]}"; do
  bucket="${PREFIX}-${env}"
  echo "=== ${bucket}"

  # 1. Création (us-east-1 n'accepte pas de LocationConstraint)
  if aws s3api head-bucket --bucket "$bucket" 2>/dev/null; then
    echo "  bucket déjà existant dans ce compte, configuration mise à jour"
  else
    if ! aws s3api create-bucket --bucket "$bucket" --region "$REGION" >/dev/null; then
      echo "  Erreur : création impossible (nom déjà pris globalement ?)." >&2
      echo "  Relancer avec un autre préfixe : $0 <prefixe>" >&2
      exit 1
    fi
    aws s3api wait bucket-exists --bucket "$bucket"
    echo "  créé"
  fi

  # 2. Blocage de tout accès public
  aws s3api put-public-access-block --bucket "$bucket" \
    --public-access-block-configuration \
    BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
  echo "  accès public bloqué"

  # 3. Versioning
  aws s3api put-bucket-versioning --bucket "$bucket" \
    --versioning-configuration Status=Enabled
  echo "  versioning activé"

  # 4. Chiffrement par défaut
  aws s3api put-bucket-encryption --bucket "$bucket" \
    --server-side-encryption-configuration \
    '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"},"BucketKeyEnabled":true}]}'
  echo "  chiffrement SSE-S3 activé"

  # 5. HTTPS obligatoire
  aws s3api put-bucket-policy --bucket "$bucket" --policy "$(cat <<EOF
{
  "Version": "2012-10-17",
  "Statement": [{
    "Sid": "DenyInsecureTransport",
    "Effect": "Deny",
    "Principal": "*",
    "Action": "s3:*",
    "Resource": ["arn:aws:s3:::${bucket}", "arn:aws:s3:::${bucket}/*"],
    "Condition": {"Bool": {"aws:SecureTransport": "false"}}
  }]
}
EOF
)"
  echo "  HTTPS imposé"
done

echo
echo "Buckets d'état présents :"
aws s3 ls | grep -- "${PREFIX}-" || true
