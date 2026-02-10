import { Component, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { Router } from '@angular/router';
import { RouterModule } from '@angular/router';
import { FormsModule } from '@angular/forms';
import { ClientService, Client } from '../../services/client.service';

@Component({
  selector: 'app-clients-list',
  standalone: true,
  imports: [CommonModule, RouterModule, FormsModule],
  templateUrl: './clients-list.component.html',
  styleUrls: ['./clients-list.component.scss']
})
export class ClientsListComponent implements OnInit {
  clients: Client[] = [];
  filteredClients: Client[] = [];
  loading = true;
  error = '';
  searchTerm = '';
  sortBy = 'recent';

  constructor(
    private clientService: ClientService,
    private router: Router
  ) { }

  ngOnInit(): void {
    this.loadClients();
  }

  loadClients(): void {
    this.loading = true;
    this.clientService.getAllClients().subscribe({
      next: (data) => {
        this.clients = data;
        this.filteredClients = [...data];
        this.applySort();
        this.loading = false;
      },
      error: (err) => {
        console.error('Erreur lors du chargement des clients:', err);
        this.error = 'Impossible de charger les clients';
        this.loading = false;
      }
    });
  }

  // 🔍 Recherche de clients
  onSearch(event: Event): void {
    const input = event.target as HTMLInputElement;
    this.searchTerm = input.value.toLowerCase();
    this.filterAndSort();
  }

  // 📊 Changement de tri
  onSortChange(event: Event): void {
    const select = event.target as HTMLSelectElement;
    this.sortBy = select.value;
    this.filterAndSort();
  }

  // 🔄 Appliquer filtre et tri
  filterAndSort(): void {
    // Filtre
    if (this.searchTerm) {
      this.filteredClients = this.clients.filter(client => 
        (client.displayName?.toLowerCase().includes(this.searchTerm)) ||
        (client.email?.toLowerCase().includes(this.searchTerm)) ||
        (client.phoneNumber?.toLowerCase().includes(this.searchTerm))
      );
    } else {
      this.filteredClients = [...this.clients];
    }

    // Tri
    this.applySort();
  }

  // 📋 Appliquer le tri
  applySort(): void {
    switch(this.sortBy) {
      case 'recent':
        this.filteredClients.sort((a, b) => {
          const dateA = new Date(a.createdAt.date).getTime();
          const dateB = new Date(b.createdAt.date).getTime();
          return dateB - dateA; // Plus récent en premier
        });
        break;
      
      case 'nameAZ':
        this.filteredClients.sort((a, b) => {
          const nameA = (a.displayName || a.email).toLowerCase();
          const nameB = (b.displayName || b.email).toLowerCase();
          return nameA.localeCompare(nameB);
        });
        break;
      
      case 'nameZA':
        this.filteredClients.sort((a, b) => {
          const nameA = (a.displayName || a.email).toLowerCase();
          const nameB = (b.displayName || b.email).toLowerCase();
          return nameB.localeCompare(nameA);
        });
        break;
    }
  }

  formatDate(dateString: string): string {
    const date = new Date(dateString);
    return date.toLocaleDateString('fr-FR', {
      day: '2-digit',
      month: 'long',
      year: 'numeric'
    });
  }

  navigateTo(route: string): void {
    this.router.navigate([route]);
  }

  getInitials(name: string): string {
    if (!name) return '?';
    const parts = name.split(' ');
    if (parts.length >= 2) {
      return (parts[0][0] + parts[1][0]).toUpperCase();
    }
    return name.substring(0, 2).toUpperCase();
  }

  getAvatarColor(index: number): string {
    const colors = [
      'linear-gradient(135deg, #667eea 0%, #764ba2 100%)',
      'linear-gradient(135deg, #f093fb 0%, #f5576c 100%)',
      'linear-gradient(135deg, #4facfe 0%, #00f2fe 100%)',
      'linear-gradient(135deg, #43e97b 0%, #38f9d7 100%)',
      'linear-gradient(135deg, #fa709a 0%, #fee140 100%)',
      'linear-gradient(135deg, #30cfd0 0%, #330867 100%)',
      'linear-gradient(135deg, #a8edea 0%, #fed6e3 100%)',
      'linear-gradient(135deg, #ff9a56 0%, #ff6a88 100%)',
    ];
    return colors[index % colors.length];
  }
}