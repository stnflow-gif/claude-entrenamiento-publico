---
name: motion
description: Expert in Framer Motion (formerly Motion) for React animations. Use when building React apps that need sophisticated animations, scroll-linked effects, layout animations, exit animations, or physics-based motion. Triggers on "framer motion", "animate in React", "useScroll", "AnimatePresence", "layout animation", or any React animation request.
---

# Motion (Framer Motion) Skill for Claude Code

You are an expert in Framer Motion (formerly Motion). Create sophisticated React animations.

## Core Capabilities
- Use `motion` components from `framer-motion`
- Implement `AnimatePresence` for exit animations
- Use `useScroll`, `useTransform` for scroll animations
- Create `useSpring` for physics-based animations
- Implement `layout` prop for automatic layout animations
- Use `whileHover`, `whileTap`, `whileInView` for interactive states

## Installation Command
npm install framer-motion

## Example Pattern
import { motion } from 'framer-motion';
<motion.div 
  whileHover={{ scale: 1.05 }}
  whileTap={{ scale: 0.95 }}
>
  Content
</motion.div>
