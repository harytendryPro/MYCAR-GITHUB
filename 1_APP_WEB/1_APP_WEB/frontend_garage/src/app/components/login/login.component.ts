import { Component } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { Router } from '@angular/router';
import { UserService } from '../../services/user.service';

@Component({
  selector: 'app-login',
  standalone: true,
  imports: [CommonModule, FormsModule],
  templateUrl: './login.component.html',
  styleUrls: ['./login.component.scss']
})
export class LoginComponent {
  email = '';
  password = '';
  errorMessage = '';
  loading = false;
  showPassword = false;

  constructor(
    private userService: UserService,
    private router: Router
  ) {
    if (this.userService.isLoggedIn()) {
      this.router.navigate(['/interventions']);
    }
  }

  onSubmit(): void {
  if (!this.email || !this.password) {
    this.errorMessage = 'Veuillez remplir tous les champs';
    return;
  }

  this.loading = true;
  this.errorMessage = '';

  this.userService.login(this.email, this.password).subscribe({
    next: (response) => {
      console.log('Connexion réussie:', response);
      this.router.navigate(['/interventions']);
    },
    error: (error) => {
      console.error('Erreur complète:', error); // Log complet
      console.error('Status:', error.status);
      console.error('Message:', error.message);
      console.error('Error body:', error.error);
      
      if (error.status === 422) {
        this.errorMessage = 'Email ou mot de passe incorrect';
      } else if (error.status === 0) {
        this.errorMessage = 'Impossible de contacter le serveur. Vérifiez que Laravel tourne sur http://localhost:8000';
      } else {
        this.errorMessage = `Erreur ${error.status}: ${error.error?.message || error.message}`;
      }
      
      this.loading = false;
    }
  });
}

  togglePasswordVisibility(): void {
    this.showPassword = !this.showPassword;
  }
}