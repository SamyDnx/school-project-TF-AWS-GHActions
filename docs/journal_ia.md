# Journal d'usage de l'IA

Outil utilisé : Claude Code (assistant IA en ligne de commande).

| Date et étape | Outil IA et objectif du prompt | Ce que j'ai retenu | Ce que j'ai vérifié, modifié ou rejeté |
|---|---|---|---|
| 14/12/2026 — Étape 1 | Claude Code : faire l'inventaire de mon Learner Lab pour vérifier qu'il est vide | Il restait des ressources d'un ancien projet Terraform (VPC, NAT Gateway, ALB, Auto Scaling Group). La NAT et l'ALB coûtent en continu, et l'ASG recrée les instances si on les supprime une par une. | J'ai fait supprimer ces ressources dans l'ordre des dépendances (ASG → ALB → NAT → EIP → SG → subnets → IGW → VPC). Les ressources du lab (VPC par défaut, stack CloudFormation, vockey) ont été gardées. J'ai vérifié qu'il ne restait plus rien. |
| 14/12/2026 — Étape 1 | Claude Code : proposer un `.gitignore` et un script de création des buckets d'état | Le bucket du backend doit exister avant `terraform init`, d'où le script hors Terraform. En us-east-1, il ne faut pas de `LocationConstraint`. Sécurisation : blocage de l'accès public, versioning, chiffrement et HTTPS obligatoire. | J'ai relu le script avant de le lancer. J'ai gardé les `.tfvars` d'environnement versionnés, puisque ce sont eux qui différencient dev, staging et prod. J'ai vérifié la configuration des buckets avec `aws s3api get-bucket-*`. |
| 14/12/2026 — Étape 1 | Claude Code : erreur `BucketAlreadyExists` sur `heh-tfstate-dev` | Les noms de buckets S3 sont uniques au niveau mondial, et le nom de l'énoncé était déjà pris. | J'ai choisi le préfixe `heh-tfstate-samydnx` (buckets `heh-tfstate-samydnx-<env>`), documenté dans le script. Je devrai l'utiliser partout (backend, `state_bucket`, workflows). |
