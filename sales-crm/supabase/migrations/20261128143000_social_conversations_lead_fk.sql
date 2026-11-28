-- Link Meta conversations to CRM leads (column already existed without FK).

do $$ begin
  alter table public.social_conversations
    add constraint social_conversations_lead_id_fkey
    foreign key (lead_id) references public.leads (id) on delete set null;
exception
  when duplicate_object then null;
end $$;

create index if not exists social_conversations_lead_id_idx
  on public.social_conversations (lead_id)
  where lead_id is not null;
