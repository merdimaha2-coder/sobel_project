# Détecteur de contours de Sobel sur FPGA

Mini-projet réalisé par Maha Merdi Elloualidine et Ibtissam Mjaidri,
encadré par M. Zakaria El Khadiri (FSA Aït Melloul, Université Ibn Zohr).

On a d'abord écrit le filtre en Python pour avoir une référence, puis
on l'a refait en VHDL et comparé les deux sorties pixel par pixel.
La cible est un Cyclone V (5CGXFC7C7F23C8).

## Dossiers

- python : modèle de référence et script de test
- vhdl : code VHDL, bancs de test et projet Quartus
- niosv : programme C pour le Nios V
- data : images de test et résultats


## Outils

Python 3, Quartus Prime Lite 25.1, Questa Altera Starter.

## Lancer le projet

Installer les bibliothèques :

    pip install -r python/requirements.txt

Simuler le banc de test dans Questa, puis comparer :

    python python/run_sobel.py compare --vectors-dir data/vectors  

