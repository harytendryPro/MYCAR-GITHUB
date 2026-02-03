import { Routes } from '@angular/router';
import { InterventionsListComponent } from './components/intervention/interventions-list.component';
import { LoginComponent } from './components/login/login.component';

export const routes: Routes = [
  { path: '', redirectTo: 'login', pathMatch: 'full' },
  { path: 'interventions', component: InterventionsListComponent },
  { path: 'login', component: LoginComponent },
];
