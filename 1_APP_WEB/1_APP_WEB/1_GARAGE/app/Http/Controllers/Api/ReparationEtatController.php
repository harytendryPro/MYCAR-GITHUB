<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\FirebaseService;
use Illuminate\Http\Request;

class ReparationEtatController extends Controller
{
    protected $firebase;

    public function __construct(FirebaseService $firebase)
    {
        $this->firebase = $firebase;
    }

    /**
     * Liste toutes les pannes détaillées
     */
    public function index()
    {
        try {
            $pannesDetaillees = $this->firebase->getAll('pannes_detaille');
            
            // Enrichir avec les données relationnelles
            foreach ($pannesDetaillees as &$panneDetaillee) {
                $panneDetaillee = $this->enrichPanneDetaillee($panneDetaillee);
            }
            
            return response()->json($pannesDetaillees);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }

    /**
     * Créer une nouvelle panne détaillée
     */
    public function store(Request $request)
    {
        $validated = $request->validate([
            'id_pannes' => 'required|string',
            'id_typePanne' => 'required|string',
            'status' => 'required|string',
        ]);

        try {
            // Vérifier que la panne principale existe
            $panne = $this->firebase->getById('pannes', $validated['id_pannes']);
            if (!$panne) {
                return response()->json(['error' => 'Panne principale non trouvée'], 404);
            }

            // Vérifier que le type de panne existe
            $typePanne = $this->firebase->getById('type_panne', $validated['id_typePanne']);
            if (!$typePanne) {
                return response()->json(['error' => 'Type de panne non trouvé'], 404);
            }

            // Créer la panne détaillée
            $panneDetaillee = $this->firebase->create('pannes_detaille', $validated);

            // Enrichir avant de retourner
            $panneDetaillee = $this->enrichPanneDetaillee($panneDetaillee);
            
            return response()->json($panneDetaillee, 201);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }

    /**
     * Afficher une panne détaillée complète
     */
    public function show(string $id)
    {
        try {
            $panneDetaillee = $this->firebase->getById('pannes_detaille', $id);
            
            if (!$panneDetaillee) {
                return response()->json(['error' => 'Panne détaillée non trouvée'], 404);
            }
            
            $panneDetaillee = $this->enrichPanneDetaillee($panneDetaillee, true);
            
            return response()->json($panneDetaillee);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }

    /**
     * Mettre à jour une panne détaillée
     */
    public function update(Request $request, string $id)
    {
        $validated = $request->validate([
            'id_pannes' => 'sometimes|string',
            'id_typePanne' => 'sometimes|string',
            'status' => 'sometimes|string',
        ]);

        try {
            // Vérifier la panne si elle est changée
            if (isset($validated['id_pannes'])) {
                $panne = $this->firebase->getById('pannes', $validated['id_pannes']);
                if (!$panne) {
                    return response()->json(['error' => 'Panne principale non trouvée'], 404);
                }
            }

            // Vérifier le type de panne si changé
            if (isset($validated['id_typePanne'])) {
                $typePanne = $this->firebase->getById('type_panne', $validated['id_typePanne']);
                if (!$typePanne) {
                    return response()->json(['error' => 'Type de panne non trouvé'], 404);
                }
            }

            $panneDetaillee = $this->firebase->update('pannes_detaille', $id, $validated);
            
            if (!$panneDetaillee) {
                return response()->json(['error' => 'Panne détaillée non trouvée'], 404);
            }
            
            $panneDetaillee = $this->enrichPanneDetaillee($panneDetaillee);
            
            return response()->json($panneDetaillee);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }

    /**
     * Supprimer une panne détaillée
     */
    public function destroy(string $id)
    {
        try {
            $this->firebase->delete('pannes_detaille', $id);
            
            return response()->json(['message' => 'Panne détaillée supprimée avec succès']);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }

    /**
     * Changer le statut d'une panne détaillée
     */
    public function changeStatus(Request $request, string $id)
    {
        $validated = $request->validate([
            'status' => 'required|string',
        ]);

        try {
            $panneDetaillee = $this->firebase->update('pannes_detaille', $id, $validated);
            
            if (!$panneDetaillee) {
                return response()->json(['error' => 'Panne détaillée non trouvée'], 404);
            }

            $panneDetaillee = $this->enrichPanneDetaillee($panneDetaillee);

            return response()->json([
                'message' => 'Statut changé avec succès',
                'panne_detaillee' => $panneDetaillee
            ]);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }

    /**
     * Récupérer toutes les pannes détaillées d'une panne principale
     */
    public function getByPanne(string $panneId)
    {
        try {
            $pannesDetaillees = $this->firebase->where('pannes_detaille', 'id_pannes', '=', $panneId);
            
            foreach ($pannesDetaillees as &$panneDetaillee) {
                $panneDetaillee = $this->enrichPanneDetaillee($panneDetaillee);
            }
            
            return response()->json($pannesDetaillees);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }

    /**
     * Récupérer toutes les pannes détaillées d'un type de panne
     */
    public function getByTypePanne(string $typePanneId)
    {
        try {
            $pannesDetaillees = $this->firebase->where('pannes_detaille', 'id_typePanne', '=', $typePanneId);
            
            foreach ($pannesDetaillees as &$panneDetaillee) {
                $panneDetaillee = $this->enrichPanneDetaillee($panneDetaillee);
            }
            
            return response()->json($pannesDetaillees);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }

    /**
     * Récupérer toutes les pannes détaillées d'un utilisateur
     */
    public function getByUser(string $userId)
    {
        try {
            // 1. Récupérer toutes les pannes de l'utilisateur
            $pannes = $this->firebase->where('pannes', 'id_user', '=', $userId);
            
            if (empty($pannes)) {
                return response()->json([]);
            }

            $panneIds = array_column($pannes, 'id');

            // 2. Récupérer les pannes détaillées (par lot de 10 max à cause de Firestore)
            $allPannesDetaillees = [];
            $chunks = array_chunk($panneIds, 10);

            foreach ($chunks as $chunk) {
                $pannesDetaillees = $this->firebase->whereIn('pannes_detaille', 'id_pannes', $chunk);
                $allPannesDetaillees = array_merge($allPannesDetaillees, $pannesDetaillees);
            }

            // 3. Enrichir chaque panne détaillée
            foreach ($allPannesDetaillees as &$panneDetaillee) {
                $panneDetaillee = $this->enrichPanneDetaillee($panneDetaillee, true);
            }

            return response()->json($allPannesDetaillees);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }

    // ========== MÉTHODES PRIVÉES ==========

    /**
     * Enrichir une panne détaillée avec les données relationnelles
     */
    private function enrichPanneDetaillee(array $panneDetaillee, bool $includeAll = false)
    {
        // 1. Récupérer le type de panne
        if (isset($panneDetaillee['id_typePanne'])) {
            $typePanne = $this->firebase->getById('types_panne', $panneDetaillee['id_typePanne']);
            $panneDetaillee['type_panne'] = $typePanne;
        }

        // 2. Récupérer la panne principale
        if (isset($panneDetaillee['id_pannes'])) {
            $panne = $this->firebase->getById('pannes', $panneDetaillee['id_pannes']);
            
            // Si on veut TOUT (includeAll), on enrichit aussi la panne
            if ($includeAll && $panne) {
                // Récupérer la voiture
                if (isset($panne['id_voiture'])) {
                    $voiture = $this->firebase->getById('voitures', $panne['id_voiture']);
                    
                    // Récupérer l'utilisateur (client) de la voiture
                    if ($voiture && isset($voiture['id_user'])) {
                        $user = $this->firebase->getById('users', $voiture['id_user']);
                        if ($user) {
                            // Supprimer les données sensibles
                            unset($user['password']);
                            unset($user['mot_de_passe']);
                            $voiture['user'] = $user;
                        }
                    }
                    
                    $panne['voiture'] = $voiture;
                }
            }
            
            $panneDetaillee['panne'] = $panne;
        }

        return $panneDetaillee;
    }
}