import { Routes } from '@angular/router';
import { InterventionsListComponent } from './components/intervention/interventions-list.component';
import { LoginComponent } from './components/login/login.component';
import { HomeComponent } from './components/accueil/home.component';
import { ClientsListComponent } from './components/client/clients-list.component';
import { ReparationsListComponent } from './components/reparation/reparations-list.component';  
import { StatistiquesComponent } from './components/statistique/statistiques.component';
import { HistoriqueComponent } from './components/historique/historique.component';

export const routes: Routes = [
  { path: '', redirectTo: 'accueil', pathMatch: 'full' },
  { path: 'accueil', component: HomeComponent },
  { path: 'interventions', component: InterventionsListComponent },
  { path: 'login', component: LoginComponent },
  { path: 'clients', component: ClientsListComponent },
  { path: 'reparations', component: ReparationsListComponent },
  { path: 'statistiques', component: StatistiquesComponent },
  { path: 'historique/:id', component: HistoriqueComponent },

];
