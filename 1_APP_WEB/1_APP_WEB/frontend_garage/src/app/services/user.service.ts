import { Injectable } from '@angular/core';
import { HttpClient, HttpHeaders } from '@angular/common/http';
import { Router } from '@angular/router';
import { Observable } from 'rxjs';
import { tap } from 'rxjs/operators';

export interface User {
  id: number;
  name: string;
  email: string;
}

export interface LoginResponse {
  message: string;
  user: User;
  access_token: string;
  token_type: string;
}

export interface LoginRequest {
  email: string;
  password: string;
}

export interface ChangePasswordRequest {
  current_password: string;
  new_password: string;
  new_password_confirmation: string;
}

@Injectable({
  providedIn: 'root'
})
export class UserService {
  private apiUrl = 'http://localhost:8001/api/auth';

  constructor(
    private http: HttpClient,
    private router: Router // 🔥 AJOUTE
  ) { }

  login(email: string, password: string): Observable<LoginResponse> {
    return this.http.post<LoginResponse>(`${this.apiUrl}/login`, { email, password })
      .pipe(
        tap(response => {
          if (response.access_token) {
            this.setToken(response.access_token);
            this.setUser(response.user);
          }
        })
      );
  }

  logout(): void {
    // Appel API backend (optionnel, si le backend doit invalider le token)
    this.http.post(`${this.apiUrl}/logout`, {}).subscribe({
      next: () => {
        this.clearStorage();
        this.router.navigate(['/accueil']); // 🔥 Redirection
      },
      error: () => {
        // Même en cas d'erreur, on déconnecte côté client
        this.clearStorage();
        this.router.navigate(['/accueil']); // 🔥 Redirection
      }
    });
  }

  // 🔥 OU VERSION SIMPLE (sans appel API backend) :
  // logout(): void {
  //   this.clearStorage();
  //   this.router.navigate(['/login']);
  // }

  getMe(): Observable<{ user: User }> {
    return this.http.get<{ user: User }>(`${this.apiUrl}/me`);
  }

  changePassword(data: ChangePasswordRequest): Observable<any> {
    return this.http.put(`${this.apiUrl}/change-password`, data);
  }

  setToken(token: string): void {
    localStorage.setItem('access_token', token);
  }

  getToken(): string | null {
    return localStorage.getItem('access_token');
  }

  setUser(user: User): void {
    localStorage.setItem('user', JSON.stringify(user));
  }

  getUser(): User | null {
    const user = localStorage.getItem('user');
    return user ? JSON.parse(user) : null;
  }

  isLoggedIn(): boolean {
    return !!this.getToken();
  }

  clearStorage(): void {
    localStorage.removeItem('access_token');
    localStorage.removeItem('user');
  }

  getAuthHeaders(): HttpHeaders {
    const token = this.getToken();
    return new HttpHeaders({
      'Authorization': `Bearer ${token}`,
      'Content-Type': 'application/json'
    });
  }
}