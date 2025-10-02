-- Enable extension
create extension if not exists pgcrypto;

-- PROFILES
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text unique,
  display_name text,
  avatar_url text,
  created_at timestamptz default now()
);

-- GROUPS
create table if not exists public.groups (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  owner_id uuid not null references public.profiles(id) on delete restrict,
  default_currency text not null default 'THB',
  created_at timestamptz default now()
);

-- GROUP MEMBERS
create table if not exists public.group_members (
  group_id uuid not null references public.groups(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  role text not null default 'member',
  joined_at timestamptz default now(),
  primary key (group_id, user_id)
);

-- EXPENSES
create table if not exists public.expenses (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups(id) on delete cascade,
  payer_id uuid not null references public.profiles(id) on delete restrict,
  description text not null,
  amount numeric(14,2) not null check (amount >= 0),
  currency text not null default 'THB',
  fx_rate numeric(18,8),
  expense_date date not null default current_date,
  created_by uuid not null references public.profiles(id),
  created_at timestamptz default now()
);

-- EXPENSE SPLITS
create table if not exists public.expense_splits (
  id uuid primary key default gen_random_uuid(),
  expense_id uuid not null references public.expenses(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete restrict,
  share_amount numeric(14,2) not null check (share_amount >= 0)
);
create index if not exists idx_splits_expense on public.expense_splits(expense_id);

-- SETTLEMENTS
create table if not exists public.settlements (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups(id) on delete cascade,
  from_user_id uuid not null references public.profiles(id),
  to_user_id uuid not null references public.profiles(id),
  amount numeric(14,2) not null check (amount > 0),
  currency text not null default 'THB',
  note text,
  settled_at timestamptz default now()
);
create index if not exists idx_settle_group on public.settlements(group_id);

-- ATTACHMENTS (receipts)
create table if not exists public.attachments (
  id uuid primary key default gen_random_uuid(),
  expense_id uuid not null references public.expenses(id) on delete cascade,
  file_path text not null,
  uploaded_by uuid not null references public.profiles(id),
  uploaded_at timestamptz default now()
);

-- INVITES
create table if not exists public.invites (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups(id) on delete cascade,
  code text not null unique,
  invited_email text,
  expires_at timestamptz,
  created_at timestamptz default now()
);

-- RLS enable
alter table public.profiles enable row level security;
alter table public.groups enable row level security;
alter table public.group_members enable row level security;
alter table public.expenses enable row level security;
alter table public.expense_splits enable row level security;
alter table public.settlements enable row level security;
alter table public.attachments enable row level security;
alter table public.invites enable row level security;

-- PROFILES policies
drop policy if exists profiles_self_select on public.profiles;
create policy profiles_self_select on public.profiles for select using ( id = auth.uid() );

drop policy if exists profiles_self_update on public.profiles;
create policy profiles_self_update on public.profiles for update using ( id = auth.uid() );

drop policy if exists profiles_insert_self on public.profiles;
create policy profiles_insert_self on public.profiles for insert with check ( id = auth.uid() );

-- Allow reading profiles of members in same group
drop policy if exists profiles_group_read on public.profiles;
create policy profiles_group_read on public.profiles
  for select using (
    exists (
      select 1 from public.group_members gm_self
      join public.group_members gm_other on gm_self.group_id = gm_other.group_id
      where gm_self.user_id = auth.uid() and gm_other.user_id = profiles.id
    )
  );

-- GROUP policies
drop policy if exists groups_select on public.groups;
create policy groups_select on public.groups
  for select using (
    exists (select 1 from public.group_members gm where gm.group_id = id and gm.user_id = auth.uid())
  );

drop policy if exists groups_insert on public.groups;
create policy groups_insert on public.groups
  for insert with check ( owner_id = auth.uid() );

drop policy if exists groups_update on public.groups;
create policy groups_update on public.groups
  for update using ( owner_id = auth.uid() );

-- GROUP MEMBERS policies
drop policy if exists gm_select on public.group_members;
create policy gm_select on public.group_members
  for select using (
    auth.uid() = user_id
    or exists (select 1 from public.group_members gm2 where gm2.group_id = group_id and gm2.user_id = auth.uid())
  );

drop policy if exists gm_insert on public.group_members;
create policy gm_insert on public.group_members
  for insert with check ( auth.uid() = user_id );

-- EXPENSES policies
drop policy if exists exp_select on public.expenses;
create policy exp_select on public.expenses
  for select using (
    exists (select 1 from public.group_members gm where gm.group_id = expenses.group_id and gm.user_id = auth.uid())
  );

drop policy if exists exp_insert on public.expenses;
create policy exp_insert on public.expenses
  for insert with check (
    exists (select 1 from public.group_members gm where gm.group_id = expenses.group_id and gm.user_id = auth.uid())
  );

-- EXPENSE SPLITS policies
drop policy if exists es_select on public.expense_splits;
create policy es_select on public.expense_splits
  for select using (
    exists (
      select 1 from public.group_members gm join public.expenses e on e.group_id = gm.group_id
      where gm.user_id = auth.uid() and e.id = expense_splits.expense_id
    )
  );

drop policy if exists es_insert on public.expense_splits;
create policy es_insert on public.expense_splits
  for insert with check (
    exists (
      select 1 from public.group_members gm join public.expenses e on e.group_id = gm.group_id
      where gm.user_id = auth.uid() and e.id = expense_splits.expense_id
    )
  );

-- SETTLEMENTS policies
drop policy if exists st_select on public.settlements;
create policy st_select on public.settlements
  for select using (
    exists (select 1 from public.group_members gm where gm.group_id = settlements.group_id and gm.user_id = auth.uid())
  );

drop policy if exists st_insert on public.settlements;
create policy st_insert on public.settlements
  for insert with check (
    exists (select 1 from public.group_members gm where gm.group_id = settlements.group_id and gm.user_id = auth.uid())
  );

-- ATTACHMENTS policies
drop policy if exists att_select on public.attachments;
create policy att_select on public.attachments
  for select using (
    exists (
      select 1 from public.expenses e join public.group_members gm on gm.group_id = e.group_id
      where e.id = attachments.expense_id and gm.user_id = auth.uid()
    )
  );

drop policy if exists att_insert on public.attachments;
create policy att_insert on public.attachments
  for insert with check (
    exists (
      select 1 from public.expenses e join public.group_members gm on gm.group_id = e.group_id
      where e.id = attachments.expense_id and gm.user_id = auth.uid()
    )
  );

-- INVITES policies
drop policy if exists inv_select on public.invites;
create policy inv_select on public.invites
  for select using (
    exists (select 1 from public.group_members gm where gm.group_id = invites.group_id and gm.user_id = auth.uid())
  );

drop policy if exists inv_insert on public.invites;
create policy inv_insert on public.invites
  for insert with check (
    exists (select 1 from public.group_members gm where gm.group_id = invites.group_id and gm.user_id = auth.uid())
  );

-- TRIGGER: auto-create profile when new user
create or replace function public.handle_new_user() returns trigger as $$
begin
  insert into public.profiles (id, email, display_name)
  values (new.id, new.email, split_part(new.email, '@', 1))
  on conflict (id) do nothing;
  return new;
end;
$$ language plpgsql security definer;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();

-- STORAGE: create receipts bucket and policies
-- Run once; ignore error if bucket exists
do $$ begin
  perform storage.create_bucket('receipts', public := false);
exception when others then null; end $$;

-- Policies on storage.objects for bucket 'receipts'
-- Allow members of a group to read/write objects under path '<group_id>/<expense_id>/*'
drop policy if exists receipts_select on storage.objects;
create policy receipts_select on storage.objects
  for select using (
    bucket_id = 'receipts' and
    exists (
      select 1 from public.group_members gm
      where gm.user_id = auth.uid()
        and gm.group_id = (split_part(storage.objects.name, '/', 1))::uuid
    )
  );

drop policy if exists receipts_insert on storage.objects;
create policy receipts_insert on storage.objects
  for insert with check (
    bucket_id = 'receipts' and
    exists (
      select 1 from public.group_members gm
      where gm.user_id = auth.uid()
        and gm.group_id = (split_part(storage.objects.name, '/', 1))::uuid
    )
  );
