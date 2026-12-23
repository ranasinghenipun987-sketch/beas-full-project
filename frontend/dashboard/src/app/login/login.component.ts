import { Component } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { Router } from '@angular/router';
import { AuthService } from '../core/services/auth.service';

@Component({ selector: 'app-login', standalone: true, imports: [CommonModule, FormsModule], template: `
<div class="auth-page"><section class="auth-brand"><div class="brand-mark">B</div><p class="eyebrow">BLOOD EMERGENCY ALERT SYSTEM</p><h1>Every response<br><span>can save a life.</span></h1><p class="brand-copy">A coordinated platform connecting hospitals with eligible blood donors during urgent needs.</p><div class="brand-note">Academic prototype · Sri Lanka</div></section>
<section class="auth-panel"><div class="auth-card"><div class="mobile-brand">BEAS <span>Portal</span></div><p class="eyebrow">{{ registering ? 'HOSPITAL REGISTRATION' : 'WELCOME BACK' }}</p><h2>{{ registering ? 'Register your hospital' : 'Sign in to BEAS' }}</h2><p class="muted">{{ registering ? 'Your account will be reviewed by an administrator.' : 'Use your registered hospital or administrator account.' }}</p>
<form (ngSubmit)="submit()"><label *ngIf="registering">Hospital name<input name="name" [(ngModel)]="form.name" required></label><label>Email address<input name="email" type="email" [(ngModel)]="form.email" required></label><label>Password<input name="password" type="password" [(ngModel)]="form.password" minlength="8" required></label>
<ng-container *ngIf="registering"><label>Contact person<input name="contact" [(ngModel)]="form.contact_person" required></label><label>Phone<input name="phone" [(ngModel)]="form.phone"></label><label>Address<input name="address" [(ngModel)]="form.address" required></label><div class="two"><label>Latitude<input name="lat" type="number" step="any" [(ngModel)]="form.lat" required></label><label>Longitude<input name="lng" type="number" step="any" [(ngModel)]="form.lng" required></label></div></ng-container>
<p class="error" *ngIf="error">{{ error }}</p><button class="primary" [disabled]="busy">{{ busy ? 'Please wait…' : (registering ? 'Submit for approval' : 'Sign in') }}</button></form>
<button class="link-button" (click)="registering = !registering; error = ''">{{ registering ? 'Already registered? Sign in' : 'Hospital needs an account? Register here' }}</button><p class="tiny">Admin accounts are created by the project administrator. Public admin registration is disabled.</p></div></section></div>` })
export class LoginComponent {
  registering = false; busy = false; error = '';
  form = { email: '', password: '', name: '', phone: '', address: '', contact_person: '', lat: 6.9271, lng: 79.8612 };
  constructor(private auth: AuthService, private router: Router) {}
  async submit(): Promise<void> { this.busy = true; this.error = ''; try {
    if (this.registering) { await this.auth.registerHospital(this.form); this.error = 'Registration submitted. Wait for administrator approval, then sign in.'; this.registering = false; }
    else { const user = await this.auth.signIn(this.form.email, this.form.password); await this.router.navigate([user.role === 'admin' ? '/admin' : '/hospital']); }
  } catch (e: any) { this.error = e?.error?.error?.message || e?.error?.msg || e?.message || 'Unable to continue. Check your details and configuration.'; }
  finally { this.busy = false; } }
}
