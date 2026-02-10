<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\FirebaseService;
use Illuminate\Http\Request;

class EtatController extends Controller
{
    protected $firebase;

    public function __construct(FirebaseService $firebase)
    {
        $this->firebase = $firebase;
    }

    /**
     * Liste tous les états
     */
    public function index()
    {
        try {
            $etats = $this->firebase->getAll('etats');
            return response()->json($etats);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }

    /**
     * Créer un nouvel état
     */
    public function store(Request $request)
    {
        $validated = $request->validate([
            'libelle' => 'required|string|max:50|unique:etats,libelle',
        ]);

        try {
            // Vérifier si le libellé existe déjà
            $existingEtats = $this->firebase->where('etats', 'libelle', '=', $validated['libelle']);
            if (!empty($existingEtats)) {
                return response()->json(['error' => 'Cet état existe déjà'], 422);
            }

            $etat = $this->firebase->create('etats', $validated);
            
            return response()->json($etat, 201);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }

    /**
     * Afficher un état
     */
    public function show(string $id)
    {
        try {
            $etat = $this->firebase->getById('etats', $id);
            
            if (!$etat) {
                return response()->json(['error' => 'État non trouvé'], 404);
            }
            
            return response()->json($etat);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }

    /**
     * Mettre à jour un état
     */
    public function update(Request $request, string $id)
    {
        $validated = $request->validate([
            'libelle' => 'sometimes|string|max:50',
        ]);

        try {
            // Vérifier si le nouveau libellé existe déjà
            if (isset($validated['libelle'])) {
                $existingEtats = $this->firebase->where('etats', 'libelle', '=', $validated['libelle']);
                foreach ($existingEtats as $existing) {
                    if ($existing['id'] !== $id) {
                        return response()->json(['error' => 'Cet état existe déjà'], 422);
                    }
                }
            }

            $etat = $this->firebase->update('etats', $id, $validated);
            
            if (!$etat) {
                return response()->json(['error' => 'État non trouvé'], 404);
            }
            
            return response()->json($etat);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }

    /**
     * Supprimer un état
     */
    public function destroy(string $id)
    {
        try {
            // Vérifier si l'état est utilisé dans reparation_etats
            $reparationEtats = $this->firebase->where('reparation_etats', 'etat_id', '=', $id);
            
            if (!empty($reparationEtats)) {
                return response()->json([
                    'error' => 'Impossible de supprimer cet état car il est utilisé'
                ], 422);
            }
            
            $this->firebase->delete('etats', $id);
            return response()->json(['message' => 'État supprimé avec succès']);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }

    /**
     * Initialiser les états par défaut
     */
    public function initializeDefaultStates()
    {
        try {
            $defaultStates = [
                'En attente',
                'En cours',
                'Terminé',
                'Annulé',
                'En pause'
            ];

            $created = [];
            foreach ($defaultStates as $libelle) {
                // Vérifier si l'état existe déjà
                $existing = $this->firebase->where('etats', 'libelle', '=', $libelle);
                
                if (empty($existing)) {
                    $etat = $this->firebase->create('etats', ['libelle' => $libelle]);
                    $created[] = $etat;
                }
            }

            return response()->json([
                'message' => 'États par défaut initialisés',
                'created' => $created
            ]);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }
}