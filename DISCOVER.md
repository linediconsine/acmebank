# Client Discussion Summary

## Audience and Platform

- Build a dedicated games section that works on both mobile and desktop.
- Most customers are in Mexico and Colombia.
- Most use phones and prefer Spanish.

## Sign-In and Progress

Sign-in is required.

- Customers can start a game on one device and continue it on another.
- Progress follows the signed-in customer across devices.
- Customers can only see their own games.
- Game history and leaderboards are optional and may be added if time permits.

## Test Environment

Before launch, provide a private, access-controlled testing environment:

- Only the team can access it.
- The environment is not public.

## Solver Requirements

### Auto-Solver

- Add a **Play** button that starts solving.
- The solver works from the beginning or from the player's current position.
- Keep the manual play limit around 10 disks. Larger puzzles are difficult to play or watch move by move.

### Supported Disk Counts

- Support at least 50 disks without errors.
- Support up to 64 disks.
- In future challenge mode, customers may jump directly to any step in a puzzle with 20 or more disks.
- Return the requested move and board state without generating the full move sequence for all 64 disks.

### Starting Position

Customers can start from any valid disk arrangement and solve from that position.

## Launch and Success

- Measure success by weekly returning players.
- Launch as soon as possible while meeting the recruiter deadlines.
- Plan for approximately 50,000 users during the first week.
- Test and scale safely for this expected traffic spike.

## Security

Follow the security standard described in Step 3 of the brief.

## Required Deliverables

- Backend and web application
- Automated tests
- GitHub repository
- A README with local setup and run instructions
- A public URL
  - Free services such as Vercel, Netlify, Cloudflare, or Render are acceptable.
  - Check each provider's current limits.
  - If public deployment is not possible, provide a one-command Docker Compose setup.
- Benchmarks
  - Record response times and payload sizes for 5, 10, 20, and 50 disks.
  - Define what “solving” means for a 50-disk puzzle.
