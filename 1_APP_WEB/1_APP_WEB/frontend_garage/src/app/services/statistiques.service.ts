import { Injectable } from '@angular/core';
import { Observable, forkJoin } from 'rxjs';
import { map } from 'rxjs/operators';
import { ClientService } from './client.service';
import { ReparationService } from './reparation.service';

export interface Statistiques {
  nombreClients: number;
  chiffreAffaires: number;
  nombreReparationsPayees: number;
}

@Injectable({
  providedIn: 'root'
})
export class StatistiquesService {
  
  constructor(
    private clientService: ClientService,
    private reparationService: ReparationService
  ) { }

  getStatistiques(): Observable<Statistiques> {
    return forkJoin({
      clients: this.clientService.getAllClients(),
      reparations: this.reparationService.getAllReparations()
    }).pipe(
      map(({ clients, reparations }) => {
        // Filtrer les réparations payées
        const reparationsPayees = reparations.filter(r => r.status === 'payer');
        
        // Calculer le chiffre d'affaires
        const chiffreAffaires = reparationsPayees.reduce((total, reparation) => {
          const montant = reparation.pannes_detaillees?.reduce((sum, panne) => {
            return sum + (panne.types_panne?.prix_reparation || 0);
          }, 0) || 0;
          return total + montant;
        }, 0);

        return {
          nombreClients: clients.length,
          chiffreAffaires: chiffreAffaires,
          nombreReparationsPayees: reparationsPayees.length
        };
      })
    );
  }

  getNombreClients(): Observable<number> {
    return this.clientService.getAllClients().pipe(
      map(clients => clients.length)
    );
  }

  getChiffreAffaires(): Observable<number> {
    return this.reparationService.getAllReparations().pipe(
      map(reparations => {
        const reparationsPayees = reparations.filter(r => r.status === 'payer');
        return reparationsPayees.reduce((total, reparation) => {
          const montant = reparation.pannes_detaillees?.reduce((sum, panne) => {
            return sum + (panne.types_panne?.prix_reparation || 0);
          }, 0) || 0;
          return total + montant;
        }, 0);
      })
    );
  }
}