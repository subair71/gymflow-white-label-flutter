# GymFlow White-Label SaaS (Flutter + Riverpod + Clean Architecture)

Multi-tenant Play Store gym management application with **zero `setState`** usage, powered by **Riverpod** (`NotifierProvider` / `StateProvider`), **GoRouter**, and **Clean Architecture** (`domain` / `data` / `presentation`).

## Architecture Highlights
- **Zero `setState`**: Every screen and reusable widget extends `ConsumerWidget` or `StatelessWidget`. All UI state (filters, tabs, toggles, search queries, form inputs, and tenant branding) lives in Riverpod providers.
- **Dynamic White-Labeling (`TenantBrandConfig`)**: Subscribing gyms load their `primary` / `primaryContainer` colors, gym name, branch, currency (`INR`, `AED`, `USD`), and member ID prefix at runtime without separate Play Store APKs.
- **16 Complete Screens across 4 Modules**:
  - **Operations**: Overview & Daily Check-Ins, QR Check-In Scanner, Workout Schedule & Class Booking, Notifications & Reminders
  - **Members**: Members Directory, Member Profile & Attendance, Member Digital Pass, Membership Enquiries & Leads
  - **Growth**: Membership Plans & Billing, Trainers & PT Assignments, Events & Ticketing, Online Presence & Public Links
  - **Admin**: Expenses & Finance Ledger, Analytics & Reports, Staff Permissions & Payroll, Gym Settings & Access Control

## Getting Started
```bash
flutter pub get
flutter run
```
