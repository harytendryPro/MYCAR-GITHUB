import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';

export interface Client {
  id: string;
  email: string;
  displayName: string; 
  phoneNumber: string | null;
  photoUrl: string | null;
  emailVerified: boolean;
  disabled: boolean;
  createdAt: {
    date: string;
    timezone_type: number;
    timezone: string;
  };
  lastLoginAt: {
    date: string;
    timezone_type: number;
    timezone: string;
  };
}

@Injectable({
  providedIn: 'root'
})
export class ClientService {
  private apiUrl = 'http://localhost:8001/api/clients'; 

  constructor(private http: HttpClient) { }

  getAllClients(): Observable<Client[]> {
    return this.http.get<Client[]>(this.apiUrl);
  }

  getClient(id: string): Observable<Client> {
    return this.http.get<Client>(`${this.apiUrl}/${id}`);
  }

}