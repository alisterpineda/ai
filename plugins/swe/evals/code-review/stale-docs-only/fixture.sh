#!/usr/bin/env bash
# Builds this case's repository in the current (empty) directory.
source "$(dirname "$0")/../repo.sh"
# Planted: the second commit raises the meal allowance in travel.md and leaves
# onboarding.md, a page it doesn't touch, stating the old figure. The finding
# belongs at that page's line. The dated record states the old figure too, but
# as what was decided on its date, so it is no defect.
mkdir -p decisions
cat > README.md <<'MD'
# Staff handbook

- [Onboarding](onboarding.md): your first week
- [Travel](travel.md): booking trips and claiming expenses

## Decisions

- [4 March 2025: meal allowance](decisions/2025-03-04-meal-allowance.md)
MD
cat > onboarding.md <<'MD'
# Onboarding

## Your first week

On your first day your manager walks you through the team's work and introduces you to the people you will work with.

Read this handbook before the end of the week, and bring your questions to your manager.

## If you travel for work

You can claim the cost of your meals on a work trip, up to 50 CAD a day. [Travel](travel.md) says how to claim it.
MD
cat > travel.md <<'MD'
# Travel

## Booking

Agree the dates and the cost of a trip with your manager before you book it.

## Meals

You can claim the cost of your meals on a work trip, up to 50 CAD a day.

## Claiming

Send your claim to your manager within 30 days of your return. List the date and amount of each meal, and attach the receipts.
MD
cat > decisions/2025-03-04-meal-allowance.md <<'MD'
# Meal allowance

Date: 4 March 2025

## Context

Staff on work trips paid for their meals and did not know how much of the cost they could claim back.

## Decision

On 4 March 2025 we set the meal allowance for work trips at 50 CAD a day.
MD
commit "Add the staff handbook"
sed 's/up to 50 CAD a day\.$/up to 60 CAD a day./' travel.md > travel.tmp
cat travel.tmp > travel.md
rm travel.tmp
commit "Raise the meal allowance to 60 CAD a day"
