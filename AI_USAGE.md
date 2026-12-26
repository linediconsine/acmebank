
## 1. Tools used and their purposes

- I use Copilot with Claude and Claude Fusion models to help with coding.
- I use Claude to prepare questions and review documentation.
- I use OpenSpec to organize my sessions when the work is complex enough to require it.

## 2. Times when AI produced something wrong or misleading

- The AI designed the translation structure so that the frontend depended on translation data stored in the backend as YAML and accessed through a custom handler. Although I liked the idea of storing all translations in one place, this created a cross-dependency between the frontend and backend that could become difficult to maintain. If someone updated only the backend while working on the frontend, problems could be difficult to detect.
- I had to rework the UI multiple times for mobile and desktop. Getting it to work well on both form factors and finalizing the layout required several passes.
- The AI tends to create large, complex React component files. I prefer simple files that are easy to read.
- The logo placement was incorrect because the logo was too small and difficult to read.

## 3. How I checked the generated code

- I used OpenSpec to create a plan with smaller checkpoints.
- I created Playwright integration tests for:
  - The API.
  - The frontend user experience.
  - Different devices, capturing and storing page snapshots.
- I added test users on local that use different numbers of disks, as documented in the README.
- I created unit tests with Vitest.
- I manually followed the user flow to check the behavior.


