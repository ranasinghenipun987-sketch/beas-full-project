import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { firstValueFrom } from 'rxjs';
import { environment } from '../../../environments/environment';
import { AuthService } from './auth.service';

@Injectable({ providedIn: 'root' })
export class ApiService {
  constructor(private http: HttpClient, private auth: AuthService) {}
  async get<T>(path: string): Promise<T> { await this.auth.refreshApiToken(); return firstValueFrom(this.http.get<T>(`${environment.apiBaseUrl}${path}`, { headers: this.auth.headers })); }
  async post<T>(path: string, body: unknown): Promise<T> { await this.auth.refreshApiToken(); return firstValueFrom(this.http.post<T>(`${environment.apiBaseUrl}${path}`, body, { headers: this.auth.headers })); }
  async patch<T>(path: string, body: unknown): Promise<T> { await this.auth.refreshApiToken(); return firstValueFrom(this.http.patch<T>(`${environment.apiBaseUrl}${path}`, body, { headers: this.auth.headers })); }
  async delete<T>(path: string): Promise<T> { await this.auth.refreshApiToken(); return firstValueFrom(this.http.delete<T>(`${environment.apiBaseUrl}${path}`, { headers: this.auth.headers })); }
}
