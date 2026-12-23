
import { Component, OnInit, OnDestroy } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { Router } from '@angular/router';
import { AuthService, BeasUser } from '../core/services/auth.service';
import { ApiService } from '../core/services/api.service';

@Component({
  selector: 'app-dashboard',
  standalone: true,
  imports: [CommonModule, FormsModule],
  template: `
    <div class="app-shell">
      <aside class="sidebar">
        <div class="brand">
          <span class="brand-mark small">B</span>
          <span>BEAS<small>OPERATIONS PORTAL</small></span>
        </div>

        <div class="side-label">WORKSPACE</div>

        <button [class.active]="tab === 'overview'" (click)="tab='overview'">
          ▦ <span>Overview</span>
        </button>

        <button *ngIf="user?.role === 'hospital'"
          [class.active]="tab === 'requests'"
          (click)="tab='requests'">
          ♡ <span>Emergency requests</span>
        </button>

        <button *ngIf="user?.role === 'admin'"
          [class.active]="tab === 'hospitals'"
          (click)="tab='hospitals'">
          ⌂ <span>Hospitals</span>
          <i *ngIf="pendingCount">{{pendingCount}}</i>
        </button>

        <button *ngIf="user?.role === 'admin'"
          [class.active]="tab === 'places'"
          (click)="tab='places'">
          ⌖ <span>Places</span>
        </button>

        <div class="side-bottom">
          <div class="user-chip">
            <div class="avatar">{{ initials }}</div>
            <div>
              <b>{{ user?.name || user?.email }}</b>
              <small>{{ user?.role | titlecase }}</small>
            </div>
          </div>

          <button class="logout" (click)="logout()">
            ↪ <span>Sign out</span>
          </button>
        </div>
      </aside>

      <main class="main">
        <header class="topbar">
          <div>
            <p class="eyebrow">BEAS / {{ tab | uppercase }}</p>
            <h1>{{ pageTitle }}</h1>
          </div>

          <div class="top-user">
            <span class="online-dot"></span>
            Connected
            <div class="avatar">{{ initials }}</div>
          </div>
        </header>

        <div class="content">
          <p class="notice">
            Academic prototype only. This system does not confirm medical
            eligibility or replace official blood-bank procedures.
          </p>

          <div class="panel"
            *ngIf="user?.role === 'hospital' && user?.status === 'pending'">
            <h2>Registration under review</h2>
            <p class="muted">
              Your hospital account is waiting for administrator approval.
              Emergency requests become available after approval.
            </p>
          </div>

          <section *ngIf="tab === 'overview' &&
            !(user?.role === 'hospital' && user?.status === 'pending')">

            <div class="welcome">
              <div>
                <p class="eyebrow">OPERATIONS SUMMARY</p>
                <h2>{{ greeting }}, {{ user?.name || 'team' }}</h2>
                <p class="muted">
                  Here is the latest activity in your BEAS workspace.
                </p>
              </div>

              <button *ngIf="user?.role === 'hospital'"
                class="primary compact"
                (click)="tab='requests'">
                + New emergency request
              </button>
            </div>

            <div class="stats">
              <article>
                <small>Total requests</small>
                <strong>{{ stats.total_requests ?? requests.length }}</strong>
                <span>All recorded requests</span>
              </article>

              <article>
                <small>Open requests</small>
                <strong>{{ stats.open_requests ?? openCount }}</strong>
                <span>Awaiting fulfilment</span>
              </article>

              <article>
                <small>Donor responses</small>
                <strong>{{ stats.responses ?? responseCount }}</strong>
                <span>Recorded responses</span>
              </article>

              <article *ngIf="user?.role === 'admin'">
                <small>Pending hospitals</small>
                <strong>{{ stats.pending_hospitals ?? pendingCount }}</strong>
                <span>Require review</span>
              </article>

              <article *ngIf="user?.role === 'hospital'">
                <small>Donors targeted</small>
                <strong>{{ totalTargeted }}</strong>
                <span>Across your requests</span>
              </article>
            </div>

            <div class="panel" *ngIf="user?.role === 'admin'">
              <div class="panel-head">
                <div>
                  <h3>Donors by blood group</h3>
                  <p class="muted">Registered donor profile distribution</p>
                </div>
              </div>

              <div class="bar-row" *ngFor="let entry of bloodGroupEntries">
                <b>{{entry[0]}}</b>
                <div class="bar-track">
                  <span [style.width.%]="bloodGroupPercent(entry[1])"></span>
                </div>
                <small>{{entry[1]}}</small>
              </div>

              <p class="empty" *ngIf="!bloodGroupEntries.length">
                No donor profiles available.
              </p>
            </div>

            <div class="panel">
              <div class="panel-head">
                <div>
                  <h3>Recent emergency requests</h3>
                  <p class="muted">
                    Latest requests and donor response progress
                  </p>
                </div>

                <button class="text-button"
                  (click)="tab='requests'"
                  *ngIf="user?.role === 'hospital'">
                  View all →
                </button>
              </div>

              <div class="table-wrap">
                <table>
                  <thead>
                    <tr>
                      <th>Blood group</th>
                      <th>Urgency</th>
                      <th>Units</th>
                      <th>Status</th>
                      <th>Targeted</th>
                      <th>Accepted</th>
                    </tr>
                  </thead>

                  <tbody>
                    <tr *ngFor="let r of requests.slice(0, 6)">
                      <td><b class="blood">{{r.blood_group}}</b></td>
                      <td>
                        <span class="pill"
                          [class.critical]="r.urgency === 'critical'">
                          {{r.urgency}}
                        </span>
                      </td>
                      <td>{{r.units_needed}}</td>
                      <td>
                        <span class="status"
                          [class.closed]="r.status !== 'open'">
                          {{r.status}}
                        </span>
                      </td>
                      <td>{{r.targeted ?? '—'}}</td>
                      <td>{{r.accepted ?? '—'}}</td>
                    </tr>

                    <tr *ngIf="!requests.length">
                      <td colspan="6" class="empty">
                        No requests have been created yet.
                      </td>
                    </tr>
                  </tbody>
                </table>
              </div>
            </div>
          </section>

          <section *ngIf="tab === 'requests' && user?.status !== 'pending'">
            <div class="section-head">
              <div>
                <h2>Emergency requests</h2>
                <p class="muted">
                  Create and monitor blood requests for your hospital.
                </p>
              </div>

              <button class="primary compact"
                (click)="showCreate = !showCreate">
                {{showCreate ? 'Close' : '＋ Create request'}}
              </button>
            </div>

            <div class="panel form-panel" *ngIf="showCreate">
              <h3>New emergency request</h3>

              <form class="request-form" (ngSubmit)="createRequest()">
                <label>
                  Blood group
                  <select name="blood" [(ngModel)]="request.blood_group">
                    <option *ngFor="let b of bloodGroups">{{b}}</option>
                  </select>
                </label>

                <label>
                  Units needed
                  <input name="units" type="number" min="1" max="100"
                    [(ngModel)]="request.units_needed">
                </label>

                <label>
                  Urgency
                  <select name="urgency" [(ngModel)]="request.urgency">
                    <option>critical</option>
                    <option>high</option>
                    <option>medium</option>
                  </select>
                </label>

                <label>
                  Matching radius (km)
                  <input name="radius" type="number" min="1" max="200"
                    [(ngModel)]="request.radius_km">
                </label>

                <button class="primary" [disabled]="busy">
                  Send request
                </button>
              </form>
            </div>

            <div class="panel" *ngFor="let r of requests">
              <div class="request-card">
                <div>
                  <span class="blood large">{{r.blood_group}}</span>

                  <span class="pill"
                    [class.critical]="r.urgency === 'critical'">
                    {{r.urgency}}
                  </span>

                  <span class="status"
                    [class.closed]="r.status !== 'open'">
                    {{r.status}}
                  </span>

                  <h3>{{r.units_needed}} units required</h3>

                  <p class="muted">
                    {{r.created_at | date:'medium'}}
                    · {{r.radius_km}} km matching radius
                  </p>
                </div>

                <div class="response-grid">
                  <div><b>{{r.targeted || 0}}</b><small>Targeted</small></div>
                  <div><b>{{r.accepted || 0}}</b><small>Accepted</small></div>
                  <div><b>{{r.declined || 0}}</b><small>Declined</small></div>
                  <div><b>{{r.on_the_way || 0}}</b><small>On the way</small></div>
                </div>

                <button *ngIf="r.status === 'open'"
                  class="outline" (click)="fulfil(r)">
                  Mark fulfilled
                </button>
              </div>
            </div>

            <p class="error" *ngIf="error">{{error}}</p>
          </section>

          <section *ngIf="tab === 'hospitals'">
            <div class="section-head">
              <div>
                <h2>Hospital verification</h2>
                <p class="muted">
                  Review hospital registration requests before allowing
                  emergency alerts.
                </p>
              </div>
            </div>

            <div class="panel table-wrap">
              <table>
                <thead>
                  <tr>
                    <th>Hospital</th>
                    <th>Contact person</th>
                    <th>Address</th>
                    <th>Status</th>
                    <th>Action</th>
                  </tr>
                </thead>

                <tbody>
                  <tr *ngFor="let h of hospitals">
                    <td>
                      <b>{{h.name}}</b>
                      <small>{{h.email}}</small>
                    </td>
                    <td>
                      {{h.contact_person}}
                      <small>{{h.phone}}</small>
                    </td>
                    <td>{{h.address || h.place_name}}</td>
                    <td>
                      <span class="status"
                        [class.closed]="h.verification_status !== 'approved'">
                        {{h.verification_status}}
                      </span>
                    </td>
                    <td class="actions">
                      <button class="approve"
                        *ngIf="h.verification_status !== 'approved'"
                        (click)="verify(h, 'approved')">
                        Approve
                      </button>

                      <button class="reject"
                        *ngIf="h.verification_status !== 'rejected'"
                        (click)="verify(h, 'rejected')">
                        Reject
                      </button>
                    </td>
                  </tr>

                  <tr *ngIf="!hospitals.length">
                    <td colspan="5" class="empty">
                      No hospital registrations found.
                    </td>
                  </tr>
                </tbody>
              </table>
            </div>
          </section>

          <section *ngIf="tab === 'places'">
            <div class="section-head">
              <div>
                <h2>Places directory</h2>
                <p class="muted">
                  Manage hospitals, blood banks and donation camps used
                  for nearby matching.
                </p>
              </div>

              <button class="primary compact"
                (click)="showPlaceForm = !showPlaceForm">
                ＋ Add place
              </button>
            </div>

            <div class="panel form-panel" *ngIf="showPlaceForm">
              <form class="request-form" (ngSubmit)="createPlace()">
                <label>
                  Name
                  <input name="pname" [(ngModel)]="place.name" required>
                </label>

                <label>
                  Type
                  <select name="ptype" [(ngModel)]="place.type">
                    <option>hospital</option>
                    <option>blood_bank</option>
                    <option>camp</option>
                  </select>
                </label>

                <label>
                  Address
                  <input name="paddress" [(ngModel)]="place.address" required>
                </label>

                <label>
                  Latitude
                  <input name="plat" type="number" step="any"
                    [(ngModel)]="place.lat" required>
                </label>

                <label>
                  Longitude
                  <input name="plng" type="number" step="any"
                    [(ngModel)]="place.lng" required>
                </label>

                <button class="primary">Save place</button>
              </form>
            </div>

            <div class="panel">
              <button class="outline" (click)="loadPlaces()">
                Refresh places
              </button>

              <p *ngFor="let p of places">
                <b>{{p.name}}</b> · {{p.type}} · {{p.address}}

                <button class="reject" (click)="deletePlace(p)">
                  Deactivate
                </button>
              </p>
            </div>
          </section>

          <p class="error" *ngIf="error && tab === 'overview'">
            {{error}}
          </p>
        </div>
      </main>
    </div>
  `
})
export class DashboardComponent implements OnInit, OnDestroy {

  user?: BeasUser;
  tab = 'overview';

  busy = false;
  showCreate = false;
  showPlaceForm = false;

  error = '';

  requests: any[] = [];
  hospitals: any[] = [];
  places: any[] = [];
  stats: any = {};

  bloodGroups = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];

  request = {
    blood_group: 'O+',
    units_needed: 2,
    urgency: 'high',
    radius_km: 20
  };

  place = {
    name: '',
    type: 'hospital',
    address: '',
    lat: 6.9271,
    lng: 79.8612
  };

  private refreshTimer?: ReturnType<typeof setInterval>;

  constructor(
    private api: ApiService,
    private auth: AuthService,
    private router: Router
  ) {}

  async ngOnInit(): Promise<void> {
    try {
      this.user = await this.auth.me();
      await this.refresh();

      this.refreshTimer = setInterval(() => {
        this.refresh();
      }, 5000);

    } catch {
      this.logout();
    }
  }

  ngOnDestroy(): void {
    if (this.refreshTimer) {
      clearInterval(this.refreshTimer);
    }
  }

  get initials(): string {
    return (this.user?.name || this.user?.email || 'B')
      .split(/[ @]/)
      .filter(Boolean)
      .slice(0, 2)
      .map(x => x[0].toUpperCase())
      .join('');
  }

  get pageTitle(): string {
    return ({
      overview: 'Overview',
      requests: 'Emergency requests',
      hospitals: 'Hospital verification',
      places: 'Places directory'
    } as any)[this.tab];
  }

  get greeting(): string {
    const h = new Date().getHours();

    return h < 12
      ? 'Good morning'
      : h < 17
        ? 'Good afternoon'
        : 'Good evening';
  }

  get pendingCount(): number {
    return this.hospitals.filter(
      h => h.verification_status === 'pending'
    ).length;
  }

  get openCount(): number {
    return this.requests.filter(
      r => r.status === 'open'
    ).length;
  }

  get responseCount(): number {
    return this.requests.reduce(
      (n, r) => n + (r.accepted || 0) +
        (r.declined || 0) + (r.on_the_way || 0),
      0
    );
  }

  get totalTargeted(): number {
    return this.requests.reduce(
      (n, r) => n + (r.targeted || 0),
      0
    );
  }

  // Donor distribution by blood group
  get bloodGroupEntries(): [string, number][] {
    const groups = this.stats?.blood_groups ?? this.stats?.donors_by_group;

    if (!groups || typeof groups !== 'object' || Array.isArray(groups)) {
      return [];
    }

    return Object.entries(groups).map(([group, count]) => [
      group,
      Math.max(0, Number(count) || 0)
    ]);
  }

  // Calculate progress bar width
  bloodGroupPercent(count: number): number {
    const max = Math.max(
      0,
      ...this.bloodGroupEntries.map(entry => entry[1])
    );

    if (max === 0) {
      return 0;
    }

    return Math.min(100, Math.max(0, (count / max) * 100));
  }

  async refresh(): Promise<void> {
    this.error = '';

    try {
      if (this.user?.role === 'admin') {
        const [s, h, r] = await Promise.all([
          this.api.get<any>('/admin/statistics'),
          this.api.get<any[]>('/admin/hospitals'),
          this.api.get<any[]>('/admin/requests')
        ]);

        this.stats = s;
        this.hospitals = h;
        this.requests = r;

      } else if (this.user?.status === 'pending') {
        this.requests = [];

      } else {
        this.requests = await this.api.get<any[]>(
          '/hospital/requests'
        );
      }

    } catch (e: any) {
      this.error =
        e?.error?.error?.message ||
        'Could not load dashboard data. Check API and database setup.';
    }
  }

  async createRequest(): Promise<void> {
    this.busy = true;
    this.error = '';

    try {
      await this.api.post('/hospital/requests', {
        ...this.request,
        idempotency_key: crypto.randomUUID()
      });

      this.showCreate = false;
      await this.refresh();

    } catch (e: any) {
      this.error =
        e?.error?.error?.message ||
        'Request could not be created.';

    } finally {
      this.busy = false;
    }
  }

  async fulfil(r: any): Promise<void> {
    try {
      await this.api.patch(
        `/hospital/requests/${r.id}/status`,
        { status: 'fulfilled' }
      );

      await this.refresh();

    } catch (e: any) {
      this.error =
        e?.error?.error?.message ||
        'Could not update request.';
    }
  }

  async verify(
    h: any,
    status: 'approved' | 'rejected'
  ): Promise<void> {
    try {
      await this.api.patch(
        `/admin/hospitals/${h.id}/verification`,
        { verification_status: status }
      );

      await this.refresh();

    } catch (e: any) {
      this.error =
        e?.error?.error?.message ||
        'Could not update hospital.';
    }
  }

  async loadPlaces(): Promise<void> {
    try {
      this.places = await this.api.get<any[]>(
        '/places?lat=6.9271&lng=79.8612&radius_km=200'
      );

    } catch {
      this.error = 'Could not load places.';
    }
  }

  async createPlace(): Promise<void> {
    try {
      await this.api.post('/admin/places', this.place);

      this.showPlaceForm = false;

      this.place = {
        name: '',
        type: 'hospital',
        address: '',
        lat: 6.9271,
        lng: 79.8612
      };

      await this.loadPlaces();

    } catch (e: any) {
      this.error =
        e?.error?.error?.message ||
        'Could not save place.';
    }
  }

  async deletePlace(p: any): Promise<void> {
    try {
      await this.api.delete(`/admin/places/${p.id}`);
      await this.loadPlaces();

    } catch (e: any) {
      this.error =
        e?.error?.error?.message ||
        'Could not deactivate place.';
    }
  }

  logout(): void {
    this.auth.signOut();
    this.router.navigate(['/login']);
  }
}
