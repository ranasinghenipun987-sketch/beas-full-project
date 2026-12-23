import { inject } from '@angular/core';
import { CanActivateFn, Router } from '@angular/router';
import { AuthService } from './services/auth.service';

export const roleGuard = (allowedRole: 'hospital' | 'admin'): CanActivateFn => async () => {
  const auth = inject(AuthService); const router = inject(Router);
  if (!auth.token) return router.createUrlTree(['/login']);
  try { const user = await auth.me(); return user.role === allowedRole ? true : router.createUrlTree(['/login']); }
  catch { auth.signOut(); return router.createUrlTree(['/login']); }
};
