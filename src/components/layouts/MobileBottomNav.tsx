import React from 'react';
import { Link, useLocation } from 'react-router-dom';
import { Home, LayoutGrid, ShoppingCart, Wrench, MessageCircle } from 'lucide-react';
import { useCart } from '@/contexts/CartContext';
import { useLanguage } from '@/contexts/LanguageContext';
import { cn } from '@/lib/utils';

/**
 * Fixed bottom tab bar shown on mobile only (hidden md+).
 * Mirrors the "Əsas / Kataloq / Səbət / Quraşdırma / Əlaqə" pattern.
 */
export const MobileBottomNav: React.FC = () => {
  const location = useLocation();
  const { totalItems } = useCart();
  const { t } = useLanguage();

  const items = [
    { label: t('nav_home') || 'Əsas', href: '/', icon: Home, match: (p: string) => p === '/' },
    { label: t('nav_catalog') || 'Kataloq', href: '/products', icon: LayoutGrid, match: (p: string) => p.startsWith('/products') },
    { label: t('cart') || 'Səbət', href: '/cart', icon: ShoppingCart, match: (p: string) => p.startsWith('/cart'), badge: totalItems },
    { label: t('nav_tools') || 'Quraşdırma', href: '/tools', icon: Wrench, match: (p: string) => p.startsWith('/tools') },
    { label: t('nav_contact') || 'Əlaqə', href: '/contact', icon: MessageCircle, match: (p: string) => p.startsWith('/contact') },
  ];

  return (
    <nav
      className="md:hidden fixed bottom-0 inset-x-0 z-50 bg-secondary border-t border-border pb-[env(safe-area-inset-bottom)]"
      aria-label="Mobile navigation"
    >
      <div className="grid grid-cols-5">
        {items.map(({ label, href, icon: Icon, match, badge }) => {
          const active = match(location.pathname);
          return (
            <Link
              key={href}
              to={href}
              className={cn(
                'relative flex flex-col items-center justify-center gap-1 py-2 text-[11px] font-medium transition-colors',
                active ? 'text-primary' : 'text-muted-foreground'
              )}
            >
              <span className="relative">
                <Icon size={20} strokeWidth={active ? 2.4 : 2} />
                {!!badge && badge > 0 && (
                  <span className="absolute -top-1.5 -right-2 min-w-[16px] h-4 px-0.5 text-[9px] font-bold flex items-center justify-center rounded-full bg-primary text-primary-foreground">
                    {badge > 9 ? '9+' : badge}
                  </span>
                )}
              </span>
              <span className="leading-none">{label}</span>
              {active && <span className="absolute top-0 inset-x-1/3 h-0.5 rounded-full bg-primary" />}
            </Link>
          );
        })}
      </div>
    </nav>
  );
};

export default MobileBottomNav;
