import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';

export interface TypePanne {
  id: string;
  nom: string;
  description: string;
  prix_reparation: number;
  dureeReparationParSeconde: number;
  created_at?: string;
}

export interface PanneDetaillee {
  id: string;
  id_pannes: string;
  id_typePanne: string;
  types_panne?: TypePanne;  
}

export interface Voiture {
  id: string;
  marque: string;
  modele: string;
  immatriculation: string;
  id_user: string;
  created_at?: string;
  en_reparation: boolean;
  user?: any;  // Optionnel, si vous voulez inclure les infos utilisateur
}

// Interface principale pour la réparation (panne)
export interface Reparation {
  id: string;
  id_user: string;
  id_voiture: string;
  status: string;
  createdAt: string | {
    date: string;
    timezone_type: number;
    timezone: string;
  };
  voiture?: Voiture;  // Enrichi par le backend
  pannes_detaillees?: PanneDetaillee[];  // Enrichi par le backend
}

@Injectable({
  providedIn: 'root'
})
export class ReparationService {
  private apiUrl = 'http://localhost:8001/api/reparations';

  constructor(private http: HttpClient) { }

  // Récupérer toutes les réparations (avec pannes_detaillees incluses)
  getAllReparations(): Observable<Reparation[]> {
    return this.http.get<Reparation[]>(this.apiUrl);
  }

  // Récupérer une réparation par ID (avec tous les détails)
  getReparation(id: string): Observable<Reparation> {
    return this.http.get<Reparation>(`${this.apiUrl}/${id}`);
  }

  // Récupérer les réparations d'un utilisateur
  getReparationsByUser(userId: string): Observable<Reparation[]> {
    return this.http.get<Reparation[]>(`${this.apiUrl}/client/${userId}`);
  }

  // Récupérer les réparations d'une voiture
  getReparationsByVoiture(voitureId: string): Observable<Reparation[]> {
    return this.http.get<Reparation[]>(`${this.apiUrl}/voiture/${voitureId}`);
  }

  // Créer une nouvelle réparation
  createReparation(reparation: {
    id_user: string;
    id_voiture: string;
    status: string;
  }): Observable<Reparation> {
    return this.http.post<Reparation>(this.apiUrl, reparation);
  }

  // Mettre à jour une réparation
  updateReparation(id: string, reparation: {
    id_user?: string;
    id_voiture?: string;
    status?: string;
  }): Observable<Reparation> {
    return this.http.put<Reparation>(`${this.apiUrl}/${id}`, reparation);
  }

  // Supprimer une réparation
  deleteReparation(id: string): Observable<any> {
    return this.http.delete(`${this.apiUrl}/${id}`);
  }
}