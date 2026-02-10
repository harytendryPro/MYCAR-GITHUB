<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;

class UserSeeder extends Seeder
{

    public function run(): void
    {
        User::create([
            'name' => 'Admin Garage',
            'email' => 'admin@garage.com',
            'password' => bcrypt('admin123'),
        ]);
    }
}