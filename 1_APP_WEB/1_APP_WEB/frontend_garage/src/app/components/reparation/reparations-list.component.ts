import { Component, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { Router } from '@angular/router';
import { RouterModule } from '@angular/router';
import { ReparationService, Reparation } from '../../services/reparation.service';

@Component({
  selector: 'app-reparations-list',
  standalone: true,
  imports: [CommonModule, RouterModule],
  templateUrl: './reparations-list.component.html',
  styleUrls: ['./reparations-list.component.scss']
})
export class ReparationsListComponent implements OnInit {
  reparations: Reparation[] = [];
  loading = true;
  error = '';

  constructor(
    private reparationService: ReparationService,
    private router: Router
  ) { }

  ngOnInit(): void {
    this.loadReparations();
  }

  loadReparations(): void {
    this.loading = true;
    this.reparationService.getAllReparations().subscribe({
      next: (data) => {
        this.reparations = data;
        this.loading = false;
      },
      error: (err) => {
        console.error('Erreur lors du chargement des réparations:', err);
        this.error = 'Impossible de charger les réparations';
        this.loading = false;
      }
    });
  }

  // 🔥 Méthode pour formater les dates
  formatDate(date: string | { date: string; timezone_type: number; timezone: string }): string {
    let dateString: string;
    
    // Gérer les deux formats de date possibles
    if (typeof date === 'string') {
      dateString = date;
    } else {
      dateString = date.date;
    }
    
    const dateObj = new Date(dateString);
    return dateObj.toLocaleDateString('fr-FR', {
      day: '2-digit',
      month: 'long',
      year: 'numeric'
    });
  }

  // 🔥 Calculer le prix total d'une réparation
  getTotalPrice(reparation: Reparation): number {
    if (!reparation.pannes_detaillees || reparation.pannes_detaillees.length === 0) {
      return 0;
    }
    
    return reparation.pannes_detaillees.reduce((total, detail) => {
      return total + (detail.types_panne?.prix_reparation || 0);
    }, 0);
  }

  // 🔥 Calculer la durée totale d'une réparation (en heures)
  getTotalDuration(reparation: Reparation): number {
    if (!reparation.pannes_detaillees || reparation.pannes_detaillees.length === 0) {
      return 0;
    }
    
    const totalSeconds = reparation.pannes_detaillees.reduce((total, detail) => {
      return total + (detail.types_panne?.dureeReparationParSeconde || 0);
    }, 0);
    
    return Math.round(totalSeconds / 3600); // Convertir en heures
  }

  // 🔥 Obtenir la classe CSS pour le statut
  getStatusClass(status: string): string {
    switch (status.toLowerCase()) {
      case 'en file d\'attente':
        return 'status-pending';
      case 'en cours':
        return 'status-in-progress';
      case 'terminé':
      case 'termine':
        return 'status-completed';
      case 'annulé':
      case 'annule':
        return 'status-cancelled';
      default:
        return 'status-pending';
    }
  }

  // 🔥 Méthode de navigation
  navigateTo(route: string): void {
    this.router.navigate([route]);
  }

  // 🔥 Voir les détails d'une réparation
  viewDetails(reparationId: string): void {
    this.router.navigate(['/reparations', reparationId]);
  }
}