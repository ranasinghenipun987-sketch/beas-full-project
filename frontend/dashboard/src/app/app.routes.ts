import { Routes } from '@angular/router';
import { roleGuard } from './core/role.guard';
import { LoginComponent } from './login/login.component';
import { DashboardComponent } from './dashboard/dashboard.component';
export const routes: Routes = [
  { path: 'login', component: LoginComponent },
  { path: 'hospital', component: DashboardComponent, canActivate: [roleGuard('hospital')] },
  { path: 'admin', component: DashboardComponent, canActivate: [roleGuard('admin')] },
  { path: '', redirectTo: 'login', pathMatch: 'full' },
  { path: '**', redirectTo: 'login' },
];
