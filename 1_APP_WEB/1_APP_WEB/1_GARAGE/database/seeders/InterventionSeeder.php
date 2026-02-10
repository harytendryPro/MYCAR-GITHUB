<?php

namespace Database\Seeders;

use Illuminate\Database\Console\Seeds\WithoutModelEvents;
use Illuminate\Database\Seeder;
use App\Models\Intervention;

class InterventionSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        $interventions = [
            ['nom' => 'Frein', 'description' => 'Vérification et entretien des freins', 'duree' => 2, 'prix' => 200],
            ['nom' => 'Vidange', 'description' => 'Changement de l\'huile moteur', 'duree' => 3, 'prix' =>500],
            ['nom' => 'Filtre', 'description' => 'Remplacement du filtre à air', 'duree' => 7, 'prix' => 300],
            ['nom' => 'Batterie', 'description' => 'Remplacement de la batterie', 'duree' => 10, 'prix' => 1000],
            ['nom' => 'Amortisseurs', 'description' => 'Contrôle et remplacement des amortisseurs', 'duree' => 6, 'prix' => 700],
            ['nom' => 'Embrayage', 'description' => 'Remplacement de l\'embrayage', 'duree' => 3, 'prix' => 250],
            ['nom' => 'Pneus', 'description' => 'Changement et équilibrage des pneus', 'duree' => 3, 'prix' => 100],
            ['nom' => 'Système de refroidissement', 'description' => 'Entretien du système de refroidissement', 'duree' => 6, 'prix' => 600],
        ];

        foreach ($interventions as $intervention) {
            Intervention::create($intervention);
        }
    }
}
