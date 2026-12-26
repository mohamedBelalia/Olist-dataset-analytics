select
    id_commande,
    id_client,
    date_commande,
    year(date_commande) as annee_commande,
    upper(statut)       as statut
from {{ source('brut', 'commandes') }}