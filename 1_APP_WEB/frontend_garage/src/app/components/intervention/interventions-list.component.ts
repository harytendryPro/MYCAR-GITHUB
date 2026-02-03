import { Component, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { InterventionService, Intervention } from '../../services/intervention.service';

@Component({
  selector: 'app-interventions-list',
  standalone: true,
  imports: [CommonModule],
  templateUrl: './interventions-list.component.html',
  styleUrls: ['./interventions-list.component.scss']
})
export class InterventionsListComponent implements OnInit {
  interventions: Intervention[] = [];
  loading = true;
  error = '';

  constructor(private interventionService: InterventionService) { }

  ngOnInit(): void {
    this.loadInterventions();
  }

  loadInterventions(): void {
    this.loading = true;
    this.interventionService.getAllInterventions().subscribe({
      next: (data) => {
        this.interventions = data;
        this.loading = false;
      },
      error: (err) => {
        console.error('Erreur lors du chargement des interventions:', err);
        this.error = 'Impossible de charger les interventions';
        this.loading = false;
      }
    });
  }
}
