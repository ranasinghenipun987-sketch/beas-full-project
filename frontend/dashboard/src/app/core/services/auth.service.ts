import { Injectable } from '@angular/core';
import { HttpClient, HttpHeaders } from '@angular/common/http';
import { firstValueFrom } from 'rxjs';
import { Account, Client } from 'appwrite';
import { environment } from '../../../environments/environment';

export interface BeasUser {
  id: string;
  role: 'hospital' | 'admin' | 'donor';
  email?: string;
  name?: string;
  status?: string;
}

@Injectable({ providedIn: 'root' })
export class AuthService {
  private readonly tokenKey = 'beas.appwrite_jwt';
  private readonly tokenExpiryKey = 'beas.appwrite_jwt_exp';
  private readonly tokenTtlMs = 10 * 60 * 1000; // Cache JWT for 10 minutes (Appwrite max is 15 min)

  private readonly client = new Client()
    .setEndpoint(environment.appwriteEndpoint)
    .setProject(environment.appwriteProjectId);

  private readonly account = new Account(this.client);

  constructor(private http: HttpClient) {}

  get token(): string | null {
    return sessionStorage.getItem(this.tokenKey);
  }

  get headers(): HttpHeaders {
    return new HttpHeaders({
      Authorization: `Bearer ${this.token ?? ''}`
    });
  }

  private async clearExistingSession(): Promise<void> {
    try {
      await this.account.deleteSession('current');
    } catch {
      // Ignore if there is no active session
    }
    sessionStorage.removeItem(this.tokenKey);
    sessionStorage.removeItem(this.tokenExpiryKey);
  }

  private async createApiToken(force = false): Promise<void> {
    const existingToken = sessionStorage.getItem(this.tokenKey);
    const expiry = Number(sessionStorage.getItem(this.tokenExpiryKey) || '0');

    if (!force && existingToken && Date.now() < expiry) {
      return;
    }

    const result = await this.account.createJWT();
    sessionStorage.setItem(this.tokenKey, result.jwt);
    sessionStorage.setItem(this.tokenExpiryKey, String(Date.now() + this.tokenTtlMs));
  }

  async signIn(email: string, password: string): Promise<BeasUser> {
    await this.clearExistingSession();
    await this.account.createEmailPasswordSession(email, password);
    await this.createApiToken(true);

    const pending = sessionStorage.getItem('beas.pending_hospital');
    if (pending) {
      await firstValueFrom(
        this.http.post(
          `${environment.apiBaseUrl}/hospital/bootstrap`,
          JSON.parse(pending),
          { headers: this.headers }
        )
      );
      sessionStorage.removeItem('beas.pending_hospital');
    }

    return this.me();
  }

  async registerHospital(data: {
    email: string;
    password: string;
    name: string;
    phone: string;
    address: string;
    contact_person: string;
    lat: number;
    lng: number;
  }): Promise<void> {
    await this.clearExistingSession();

    await this.account.create(
      crypto.randomUUID(),
      data.email,
      data.password,
      data.name
    );

    await this.account.createEmailPasswordSession(data.email, data.password);
    await this.createApiToken(true);

    const registration = {
      name: data.name,
      phone: data.phone,
      address: data.address,
      contact_person: data.contact_person,
      lat: data.lat,
      lng: data.lng
    };

    await firstValueFrom(
      this.http.post(
        `${environment.apiBaseUrl}/hospital/bootstrap`,
        registration,
        { headers: this.headers }
      )
    );
  }

  async refreshApiToken(): Promise<void> {
    await this.createApiToken(false);
  }

  async me(): Promise<BeasUser> {
    await this.createApiToken(false);
    return firstValueFrom(
      this.http.get<BeasUser>(
        `${environment.apiBaseUrl}/me`,
        { headers: this.headers }
      )
    );
  }

  async signOut(): Promise<void> {
    await this.clearExistingSession();
  }
}