import { Component } from '@angular/core';
import { CommonModule } from '@angular/common';
import { Router, RouterModule } from '@angular/router';

@Component({
  selector: 'app-home',
  standalone: true,
  imports: [CommonModule, RouterModule],
  templateUrl: './home.component.html',
  styleUrls: ['./home.component.scss']
})
export class HomeComponent {
  features = [
    {
      icon: 'users',
      title: 'Gestion des clients',
      description: 'Gérez facilement votre base de clients et leur historique',
      link: '/clients'
    },
    {
      icon: 'tools',
      title: 'Suivi des réparations',
      description: 'Suivez toutes vos interventions en temps réel',
      link: '/reparations'
    },
    {
      icon: 'chart',
      title: 'Tableau de bord',
      description: 'Visualisez vos statistiques et performances',
      link: '/dashboard'
    }
  ];

  constructor(private router: Router) {}

  navigateTo(route: string): void {
    this.router.navigate([route]);
  }
}