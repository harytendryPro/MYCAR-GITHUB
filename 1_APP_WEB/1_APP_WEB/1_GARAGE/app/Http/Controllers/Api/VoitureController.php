<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\FirebaseService;
use Illuminate\Http\Request;

class VoitureController extends Controller
{
    protected $firebase;

    public function __construct(FirebaseService $firebase)
    {
        $this->firebase = $firebase;
    }

    /**
     * Liste toutes les voitures
     */
    public function index()
    {
        try {
            $voitures = $this->firebase->getAll('voitures');
            
            // Enrichir avec les données du client
            foreach ($voitures as &$voiture) {
                if (isset($voiture['id_client'])) {
                    $client = $this->firebase->getById('clients', $voiture['id_client']);
                    if ($client) {
                        unset($client['mot_de_passe']);
                        $voiture['client'] = $client;
                    }
                }
            }
            
            return response()->json($voitures);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }


    public function store(Request $request)
    {
        $validated = $request->validate([
            'marque' => 'required|string|max:50',
            'modele' => 'required|string|max:50',
            'annee' => 'required|integer|min:1900|max:' . (date('Y') + 1),
            'numero' => 'required|string|max:20', // immatriculation
            'id_client' => 'required|string',
        ]);

        try {
            // Vérifier que le client existe
            $client = $this->firebase->getById('clients', $validated['id_client']);
            if (!$client) {
                return response()->json(['error' => 'Client non trouvé'], 404);
            }

            // Vérifier si le numéro d'immatriculation existe déjà
            $existingVoiture = $this->firebase->where('voitures', 'numero', '=', $validated['numero']);
            if (!empty($existingVoiture)) {
                return response()->json(['error' => 'Ce numéro d\'immatriculation existe déjà'], 422);
            }

            $voiture = $this->firebase->create('voitures', $validated);
            
            return response()->json($voiture, 201);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }

    /**
     * Afficher une voiture
     */
    public function show(string $id)
    {
        try {
            $voiture = $this->firebase->getById('voitures', $id);
            
            if (!$voiture) {
                return response()->json(['error' => 'Voiture non trouvée'], 404);
            }
            
            // Enrichir avec les données du client
            if (isset($voiture['id_client'])) {
                $client = $this->firebase->getById('clients', $voiture['id_client']);
                if ($client) {
                    unset($client['mot_de_passe']);
                    $voiture['client'] = $client;
                }
            }

            // Récupérer l'historique des réparations
            $reparations = $this->firebase->where('reparations', 'id_voiture', '=', $id);
            $voiture['reparations'] = $reparations;
            
            return response()->json($voiture);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }

    /**
     * Mettre à jour une voiture
     */
    public function update(Request $request, string $id)
    {
        $validated = $request->validate([
            'marque' => 'sometimes|string|max:50',
            'modele' => 'sometimes|string|max:50',
            'annee' => 'sometimes|integer|min:1900|max:' . (date('Y') + 1),
            'numero' => 'sometimes|string|max:20',
            'id_client' => 'sometimes|string',
        ]);

        try {
            // Si on change le numéro, vérifier qu'il n'existe pas déjà
            if (isset($validated['numero'])) {
                $existingVoitures = $this->firebase->where('voitures', 'numero', '=', $validated['numero']);
                foreach ($existingVoitures as $existing) {
                    if ($existing['id'] !== $id) {
                        return response()->json(['error' => 'Ce numéro d\'immatriculation existe déjà'], 422);
                    }
                }
            }

            // Si on change le client, vérifier qu'il existe
            if (isset($validated['id_client'])) {
                $client = $this->firebase->getById('clients', $validated['id_client']);
                if (!$client) {
                    return response()->json(['error' => 'Client non trouvé'], 404);
                }
            }

            $voiture = $this->firebase->update('voitures', $id, $validated);
            
            if (!$voiture) {
                return response()->json(['error' => 'Voiture non trouvée'], 404);
            }
            
            return response()->json($voiture);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }

    /**
     * Supprimer une voiture
     */
    public function destroy(string $id)
    {
        try {
            // Vérifier si la voiture a des réparations
            $reparations = $this->firebase->where('reparations', 'id_voiture', '=', $id);
            
            if (!empty($reparations)) {
                return response()->json([
                    'error' => 'Impossible de supprimer cette voiture car elle a des réparations'
                ], 422);
            }
            
            $this->firebase->delete('voitures', $id);
            return response()->json(['message' => 'Voiture supprimée avec succès']);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }

    /**
     * Récupérer les voitures d'un client spécifique
     */
    public function getByClient(string $clientId)
    {
        try {
            $voitures = $this->firebase->where('voitures', 'id_client', '=', $clientId);
            return response()->json($voitures);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }
}