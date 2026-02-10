<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\FirebaseService;
use Illuminate\Http\Request;

class ClientController extends Controller
{
    protected $firebase;

    public function __construct(FirebaseService $firebase)
    {
        $this->firebase = $firebase;
    }

    public function index()
    {
        try {
            $users = $this->firebase->getAllAuthUsers();
            return response()->json($users);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }

    public function store(Request $request)
    {
        $validated = $request->validate([
            'email' => 'required|email',
            'password' => 'required|string|min:6',
            'displayName' => 'nullable|string|max:100',
            'phoneNumber' => 'nullable|string',
        ]);

        try {
            $user = $this->firebase->createAuthUser($validated);
            
            return response()->json($user, 201);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }


    public function show(string $uid)
    {
        try {
            $user = $this->firebase->getAuthUserById($uid);
            return response()->json($user);
        } catch (\Exception $e) {
            return response()->json(['error' => 'Utilisateur non trouvé'], 404);
        }
    }


    public function update(Request $request, string $uid)
    {
        $validated = $request->validate([
            'email' => 'sometimes|email',
            'password' => 'sometimes|string|min:6',
            'displayName' => 'sometimes|string|max:100',
            'phoneNumber' => 'sometimes|string',
        ]);

        try {
            $user = $this->firebase->updateAuthUser($uid, $validated);
            return response()->json($user);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }


    public function destroy(string $uid)
    {
        try {
            $this->firebase->deleteAuthUser($uid);
            return response()->json(['message' => 'Utilisateur supprimé avec succès']);
        } catch (\Exception $e) {
            return response()->json(['error' => $e->getMessage()], 500);
        }
    }


    public function getByEmail(Request $request)
    {
        $validated = $request->validate([
            'email' => 'required|email',
        ]);

        try {
            $user = $this->firebase->getAuthUserByEmail($validated['email']);
            return response()->json($user);
        } catch (\Exception $e) {
            return response()->json(['error' => 'Utilisateur non trouvé'], 404);
        }
    }
}