<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Intervention;
use Illuminate\Http\Request;

class InterventionController extends Controller
{
    public function index()
    {
        return Intervention::all();
    }

    public function store(Request $request)
    {
        $validated = $request->validate([
            'nom' => 'required|string|unique:interventions',
            'description' => 'nullable|string',
            'duree' => 'required|integer',
            'prix' => 'required|numeric',
        ]);

        return Intervention::create($validated);
    }

    public function show(string $id)
    {
        return Intervention::findOrFail($id);
    }

    public function update(Request $request, string $id)
    {
        $intervention = Intervention::findOrFail($id);
        $validated = $request->validate([
            'nom' => 'sometimes|string|unique:interventions,nom,' . $id,
            'description' => 'nullable|string',
            'duree' => 'sometimes|integer',
            'prix' => 'sometimes|numeric',
        ]);

        $intervention->update($validated);
        return $intervention;
    }

    public function destroy(string $id)
    {
        Intervention::findOrFail($id)->delete();
        return response()->json(['message' => 'Intervention supprimée'], 200);
    }
}
