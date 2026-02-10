import { Component, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ActivatedRoute, Router, RouterModule } from '@angular/router';
import { ReparationService, Reparation } from '../../services/reparation.service';
import { Location } from '@angular/common';

interface ClientInfo {
  id: string;
  email: string;
  displayName?: string;
  photoUrl?: string;
}

@Component({
  selector: 'app-client-historique',
  standalone: true,
  imports: [CommonModule, RouterModule],
  templateUrl: './historique.component.html',
  styleUrls: ['./historique.component.scss']
})
export class HistoriqueComponent implements OnInit {
  reparations: Reparation[] = [];
  clientInfo: ClientInfo | null = null;
  clientId: string = '';
  loading = true;
  error = '';

  constructor(
    private route: ActivatedRoute,
    private router: Router,
    private location: Location,
    private reparationService: ReparationService
  ) { }

  ngOnInit(): void {
    this.clientId = this.route.snapshot.paramMap.get('id') || '';
    if (this.clientId) {
      this.loadClientReparations();
    } else {
      this.error = 'ID client manquant';
      this.loading = false;
    }
  }

  loadClientReparations(): void {
    this.loading = true;
    this.reparationService.getReparationsByUser(this.clientId).subscribe({
      next: (data) => {
        this.reparations = data.sort((a, b) => {
          const dateA = this.getDateString(a.createdAt);
          const dateB = this.getDateString(b.createdAt);
          return new Date(dateB).getTime() - new Date(dateA).getTime();
        });
        
        // Extraire les infos du client depuis la première réparation
        if (this.reparations.length > 0 && this.reparations[0].voiture?.user) {
          const user = this.reparations[0].voiture.user;
          this.clientInfo = {
            id: this.clientId,
            email: user.email || '',
            displayName: user.displayName || user.email,
            photoUrl: user.photoUrl || null
          };
        } else {
          // Si pas de données user, utiliser l'ID
          this.clientInfo = {
            id: this.clientId,
            email: 'Client',
            displayName: 'Client'
          };
        }
        
        this.loading = false;
      },
      error: (err) => {
        console.error('Erreur lors du chargement de l\'historique:', err);
        this.error = 'Impossible de charger l\'historique du client';
        this.loading = false;
      }
    });
  }

  // Retour à la page précédente
  goBack(): void {
    this.location.back();
  }

  // Formater les dates
  getDateString(date: string | { date: string; timezone_type: number; timezone: string }): string {
    return typeof date === 'string' ? date : date.date;
  }

  formatDate(date: string | { date: string; timezone_type: number; timezone: string }): string {
    const dateString = this.getDateString(date);
    const dateObj = new Date(dateString);
    return dateObj.toLocaleDateString('fr-FR', {
      day: '2-digit',
      month: 'short',
      year: 'numeric'
    });
  }

  // Calculer le prix total d'une réparation
  getTotalPrice(reparation: Reparation): number {
    if (!reparation.pannes_detaillees || reparation.pannes_detaillees.length === 0) {
      return 0;
    }
    
    return reparation.pannes_detaillees.reduce((total, detail) => {
      return total + (detail.types_panne?.prix_reparation || 0);
    }, 0);
  }

  // Calculer la durée totale d'une réparation (en heures)
  getTotalDuration(reparation: Reparation): number {
    if (!reparation.pannes_detaillees || reparation.pannes_detaillees.length === 0) {
      return 0;
    }
    
    const totalSeconds = reparation.pannes_detaillees.reduce((total, detail) => {
      return total + (detail.types_panne?.dureeReparationParSeconde || 0);
    }, 0);
    
    return Math.round(totalSeconds / 3600);
  }

  // Calculer le total dépensé par le client
  getTotalSpent(): number {
    return this.reparations.reduce((total, reparation) => {
      return total + this.getTotalPrice(reparation);
    }, 0);
  }

  // Obtenir la classe CSS pour le statut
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

  // Obtenir les initiales
  getInitials(name: string): string {
    if (!name) return '?';
    const parts = name.split(' ');
    if (parts.length >= 2) {
      return (parts[0][0] + parts[1][0]).toUpperCase();
    }
    return name.substring(0, 2).toUpperCase();
  }

  // Couleur d'avatar
  getAvatarColor(): string {
    const colors = [
      'linear-gradient(135deg, #667eea 0%, #764ba2 100%)',
      'linear-gradient(135deg, #f093fb 0%, #f5576c 100%)',
      'linear-gradient(135deg, #4facfe 0%, #00f2fe 100%)',
      'linear-gradient(135deg, #43e97b 0%, #38f9d7 100%)',
      'linear-gradient(135deg, #fa709a 0%, #fee140 100%)',
    ];
    const index = this.clientId ? this.clientId.charCodeAt(0) % colors.length : 0;
    return colors[index];
  }
}