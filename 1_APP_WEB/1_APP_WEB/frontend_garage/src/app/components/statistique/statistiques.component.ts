import { Component, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { RouterModule } from '@angular/router';
import { StatistiquesService, Statistiques } from '../../services/statistiques.service';
import { UserService } from '../../services/user.service';

@Component({
  selector: 'app-statistiques',
  standalone: true,
  imports: [CommonModule, RouterModule],
  templateUrl: './statistiques.component.html',
  styleUrls: ['./statistiques.component.scss']
})

export class StatistiquesComponent implements OnInit {
  statistiques: Statistiques | null = null;
  loading = true;
  error = '';

  constructor(
    private statistiquesService: StatistiquesService,
    private userService: UserService
  ) { }

  ngOnInit(): void {
    this.loadStatistiques();
  }

  logout(): void {
    this.userService.logout();
  }

  loadStatistiques(): void {
    this.loading = true;
    this.statistiquesService.getStatistiques().subscribe({
      next: (data) => {
        this.statistiques = data;
        this.loading = false;
      },
      error: (err) => {
        console.error('Erreur lors du chargement des statistiques:', err);
        this.error = 'Impossible de charger les statistiques';
        this.loading = false;
      }
    });  
  }
}