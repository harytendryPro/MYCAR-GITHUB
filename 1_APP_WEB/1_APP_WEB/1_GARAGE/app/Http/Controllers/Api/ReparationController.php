<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\FirebaseService;
use Illuminate\Http\Request;

class ReparationController extends Controller
{
    protected $firebase;

    public function __construct(FirebaseService $firebase)
    {
        $this->firebase = $firebase;
    }

    /**
     * Liste toutes les pannes (réservations)
     */
    public function index()
    {
        try {
            $pannes = $this->firebase->getAll('pannes');
            
            // Enrichir avec les données relationnelles
            foreach ($pannes as &$panne) {
                $panne = $this->enrichPanne($panne);
            }
            
            return response()->json($pannes);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }

    /**
     * Créer une nouvelle panne
     */
    public function store(Request $request)
    {
        $validated = $request->validate([
            'id_user' => 'required|string',
            'id_voiture' => 'required|string',
            'status' => 'required|string',
        ]);

        try {
            // Vérifier que la voiture existe
            $voiture = $this->firebase->getById('voitures', $validated['id_voiture']);
            if (!$voiture) {
                return response()->json(['error' => 'Voiture non trouvée'], 404);
            }

            // Ajouter la date de création
            $validated['createdAt'] = new \DateTime();

            // Créer la panne
            $panne = $this->firebase->create('pannes', $validated);

            // Enrichir avant de retourner
            $panne = $this->enrichPanne($panne);
            
            return response()->json($panne, 201);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }

    /**
     * Afficher une panne complète
     */
    public function show(string $id)
    {
        try {
            $panne = $this->firebase->getById('pannes', $id);
            
            if (!$panne) {
                return response()->json(['error' => 'Panne non trouvée'], 404);
            }
            
            $panne = $this->enrichPanne($panne, true);
            
            return response()->json($panne);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }

    /**
     * Mettre à jour une panne
     */
    public function update(Request $request, string $id)
    {
        $validated = $request->validate([
            'id_user' => 'sometimes|string',
            'id_voiture' => 'sometimes|string',
            'status' => 'sometimes|string',
        ]);

        try {
            // Vérifier la voiture si elle est changée
            if (isset($validated['id_voiture'])) {
                $voiture = $this->firebase->getById('voitures', $validated['id_voiture']);
                if (!$voiture) {
                    return response()->json(['error' => 'Voiture non trouvée'], 404);
                }
            }

            $panne = $this->firebase->update('pannes', $id, $validated);
            
            if (!$panne) {
                return response()->json(['error' => 'Panne non trouvée'], 404);
            }
            
            $panne = $this->enrichPanne($panne);
            
            return response()->json($panne);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }

    /**
     * Supprimer une panne
     */
    public function destroy(string $id)
    {
        try {
            // Supprimer d'abord toutes les pannes détaillées associées
            $pannesDetaillees = $this->firebase->where('pannes_detaille', 'id_pannes', '=', $id);
            
            foreach ($pannesDetaillees as $panneDetaillee) {
                $this->firebase->delete('pannes_detaille', $panneDetaillee['id']);
            }
            
            // Puis supprimer la panne principale
            $this->firebase->delete('pannes', $id);
            
            return response()->json(['message' => 'Panne supprimée avec succès']);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }

    public function getByClients(string $clientId)
    {
        try {
            $pannes = $this->firebase->where('pannes', 'id_user', '=', $clientId);
            
            foreach ($pannes as &$panne) {
                $panne = $this->enrichPanne($panne, true);
            }
            
            return response()->json($pannes);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    } 
    /**
     * Récupérer toutes les pannes d'un utilisateur
     */
    public function getByUser(string $userId)
    {
        try {
            $pannes = $this->firebase->where('pannes', 'id_user', '=', $userId);
            
            foreach ($pannes as &$panne) {
                $panne = $this->enrichPanne($panne);
            }
            
            return response()->json($pannes);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }

    /**
     * Récupérer toutes les pannes d'une voiture
     */
    public function getByVoiture(string $voitureId)
    {
        try {
            $pannes = $this->firebase->where('pannes', 'id_voiture', '=', $voitureId);
            
            foreach ($pannes as &$panne) {
                $panne = $this->enrichPanne($panne);
            }
            
            return response()->json($pannes);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }

    private function enrichPanne(array $panne, bool $includeUserDetails = false)
    {
        if (isset($panne['id_voiture'])) {
            $voiture = $this->firebase->getById('voitures', $panne['id_voiture']);
            
            if ($includeUserDetails && $voiture && isset($voiture['id_user'])) {
                $user = $this->firebase->getById('users', $voiture['id_user']);
                if ($user) {
                    unset($user['password']);
                    unset($user['mot_de_passe']);
                    $voiture['user'] = $user;
                }
            }
            
            $panne['voiture'] = $voiture;
        }

        $pannesDetaillees = $this->firebase->where('pannes_detaille', 'id_pannes', '=', $panne['id']);
        
        foreach ($pannesDetaillees as &$panneDetaillee) {
            if (isset($panneDetaillee['id_typePanne'])) {
                $typePanne = $this->firebase->getById('types_panne', $panneDetaillee['id_typePanne']);
                $panneDetaillee['types_panne'] = $typePanne;
            }
        }
        
        $panne['pannes_detaillees'] = $pannesDetaillees;

        return $panne;
    }
}