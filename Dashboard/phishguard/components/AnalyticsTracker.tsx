"use client";

import { useEffect } from 'react';
import { usePathname } from 'next/navigation';

declare global {
  interface Window {
    gtag?: (...args: any[]) => void;
  }
}

export default function AnalyticsTracker({ trackingId }: { trackingId: string }) {
  const pathname = usePathname();

  useEffect(() => {
    if (window.gtag) {
      window.gtag('config', trackingId, { page_path: pathname });
    }
  }, [pathname, trackingId]);

  return null;
}
