# ---------------------------------------------------------------------------
# Surcouche OPTIONNELLE de l'image officielle WIDOCO.
# Utile uniquement si vous voulez :
#   - construire depuis les sources (pour suivre la branche master) ;
#   - figer des options JVM (mémoire, proxy TLS...) ;
#   - ajouter des outils au conteneur.
#
# Par défaut, docker-compose.yml utilise ghcr.io/dgarijo/widoco:v1.4.26
# et ce fichier ne sert pas. Pour l'activer :
#   1. dans docker-compose.yml : commenter « image: », décommenter « build: . »
#   2. docker compose build
# ---------------------------------------------------------------------------

FROM ghcr.io/dgarijo/widoco:v1.4.26

# Exemple : augmenter la mémoire allouée à la JVM pour les grosses ontologies
ENV JAVA_OPTS=-Xmx4g

# Exemple : ajouter un paquet système
# USER root
# RUN apt-get update && apt-get install -y --no-install-recommends \
#     graphviz && rm -rf /var/lib/apt/lists/*
# USER widoco