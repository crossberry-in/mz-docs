'use client';
import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { useEffect, useRef, useState } from 'react';
import { Search, Github, ArrowUpRight, ChevronDown, ChevronRight, Sun, Moon, Menu, X, CornerDownLeft, FileText, MessageSquare, Command } from 'lucide-react';
import { DocIcon, Mark } from './icons';

export default function DocsShell({ docs, sections, children }) {
  const pathname = usePathname();
  const active = docs.find(doc => doc.href === pathname || doc.href.replace(/\/$/, '') === pathname || pathname === `/docs/${doc.slug}/`);
  const [mobile, setMobile] = useState(false);
  const [theme, setTheme] = useState('dark');
  const [collapsed, setCollapsed] = useState([]);
  const [query, setQuery] = useState('');
  const [selected, setSelected] = useState(0);
  const [activeHeading, setActiveHeading] = useState('');
  const dialog = useRef(null);
  const search = useRef(null);
  const resultRefs = useRef([]);
  const lastFocus = useRef(null);
  const results = docs.filter(d => `${d.title} ${d.description} ${d.content}`.toLowerCase().includes(query.trim().toLowerCase()));

  function openSearch() { lastFocus.current = document.activeElement; setQuery(''); setSelected(0); dialog.current.showModal(); requestAnimationFrame(() => search.current?.focus()); }
  function closeSearch() { dialog.current.close(); lastFocus.current?.focus(); }
  useEffect(() => {
    setTheme(document.documentElement.dataset.theme || 'dark');
    const handler = e => { if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === 'k') { e.preventDefault(); if (dialog.current.open) dialog.current.close(); else { lastFocus.current = document.activeElement; dialog.current.showModal(); search.current?.focus(); } } };
    window.addEventListener('keydown', handler);
    return () => window.removeEventListener('keydown', handler);
  }, []);
  useEffect(() => { setMobile(false); dialog.current?.close(); setActiveHeading(''); }, [pathname]);
  useEffect(() => {
    const observer = new IntersectionObserver(entries => { for (const e of entries) if (e.isIntersecting) setActiveHeading(e.target.id); }, { rootMargin: '-90px 0px -65% 0px' });
    document.querySelectorAll('article h2[id]').forEach(el => observer.observe(el));
    return () => observer.disconnect();
  }, [pathname]);
  useEffect(() => {
    if (!mobile) return;
    const listener = e => { if (e.key === 'Escape') setMobile(false); };
    window.addEventListener('keydown', listener);
    return () => window.removeEventListener('keydown', listener);
  }, [mobile]);
  function toggleTheme() { const value = theme === 'dark' ? 'light' : 'dark'; setTheme(value); document.documentElement.dataset.theme = value; try { localStorage.setItem('mozhi-theme', value); } catch {} }

  return <>
    <a className="skip-link" href="#main-content">Skip to content</a>
    <header className="site-header">
      <div className="header-inner">
        <Link className="brand" href="/" aria-label="Mozhi docs home"><Mark /><span>mozhi<span className="brand-docs"> / docs</span></span></Link>
        <span className="version-badge">source 3.19.1 <span className="version-dot" /></span>
        <nav className="header-nav" aria-label="Main navigation"><Link href="/" className="current">Documentation</Link><Link href="/docs/roadmap/">Roadmap</Link><a href="https://github.com/crossberry-in/mz-docs/releases" target="_blank" rel="noreferrer">Releases <ArrowUpRight size={12} /></a></nav>
        <div className="header-actions"><a className="icon-button github-header" href="https://github.com/crossberry-in/mz-docs" target="_blank" rel="noreferrer" aria-label="GitHub repository"><Github size={18} /></a><span className="header-divider" /><button className="icon-button" onClick={toggleTheme} aria-label={`Switch to ${theme === 'dark' ? 'light' : 'dark'} mode`}>{theme === 'dark' ? <Sun size={18} /> : <Moon size={18} />}</button><button className="icon-button mobile-menu" onClick={() => setMobile(!mobile)} aria-expanded={mobile} aria-controls="docs-navigation" aria-label="Toggle navigation">{mobile ? <X size={20} /> : <Menu size={20} />}</button></div>
      </div>
    </header>
    <div className="workspace">
      {mobile && <button className="mobile-backdrop" aria-label="Close navigation" onClick={() => setMobile(false)} />}
      <aside className={`sidebar ${mobile ? 'is-open' : ''}`} id="docs-navigation" aria-label="Documentation navigation">
        <button className="search-trigger" onClick={openSearch}><Search size={16} /><span>Search documentation...</span><kbd>⌘ K</kbd></button>
        <div className="sidebar-scroll">
          {sections.map(section => <div className="nav-section" key={section}>
            <button className="section-title" onClick={() => setCollapsed(old => old.includes(section) ? old.filter(s => s !== section) : [...old, section])} aria-expanded={!collapsed.includes(section)}>{section}<ChevronDown size={13} className={collapsed.includes(section) ? 'rotated' : ''} /></button>
            {!collapsed.includes(section) && <nav aria-label={section}>{docs.filter(d => d.section === section).map(d => <Link key={d.slug} href={d.href} onClick={() => setMobile(false)} aria-current={active?.slug === d.slug ? 'page' : undefined} className={`nav-link ${active?.slug === d.slug ? 'active' : ''}`}><DocIcon name={d.icon} /><span>{d.title}</span>{active?.slug === d.slug && <span className="active-dot" />}</Link>)}</nav>}
          </div>)}
          <div className="sidebar-links"><a href="https://github.com/crossberry-in/mz-docs" target="_blank" rel="noreferrer"><Github size={15} />GitHub repository<ArrowUpRight size={12} /></a><a href="https://github.com/crossberry-in/mz-docs/issues" target="_blank" rel="noreferrer"><MessageSquare size={15} />Help & feedback<ArrowUpRight size={12} /></a></div>
        </div>
        <div className="sidebar-bottom"><span className="tiny-mark">மொ</span><div>A little language.<br /><strong>A lot of possibility.</strong></div><span className="sidebar-sparkle">✧</span></div>
      </aside>
      <main id="main-content" className="main-pane">{children}<footer className="site-footer"><span>Made for curious minds.</span><span>Mozhi <span className="footer-dot">·</span> மொழி</span></footer></main>
      {active && <aside className="page-outline" aria-label="On this page"><div className="outline-sticky"><div className="outline-label"><span className="outline-lines">☷</span> On this page</div><nav>{active.headings.map(h => <a key={h.id} className={activeHeading === h.id || (!activeHeading && h.id === active.headings[0]?.id) ? 'selected' : ''} href={`#${h.id}`}>{h.title}</a>)}</nav><div className="outline-links"><a href={`https://github.com/crossberry-in/mz-docs/edit/${process.env.NEXT_PUBLIC_DOCS_BRANCH || 'main'}/content/${active.slug}.md`} target="_blank" rel="noreferrer"><FileText size={14} />Edit this page<ArrowUpRight size={12} /></a><a href="https://github.com/crossberry-in/mz-docs/issues/new" target="_blank" rel="noreferrer"><CircleFeedback />Give us feedback<ArrowUpRight size={12} /></a></div><div className="outline-note"><span className="note-dot" /> Built in the open.<p>Better with your ideas.</p><Link href="/docs/contributing/">Contribute to the docs <ArrowUpRight size={12} /></Link></div></div></aside>}
    </div>
    <dialog ref={dialog} className="search-dialog" onClick={e => { if (e.target === dialog.current) closeSearch(); }}>
      <div className="search-modal"><div className="search-input-wrap"><Search size={20} /><input ref={search} value={query} placeholder="What would you like to learn?" aria-label="Search documentation" role="combobox" aria-controls="search-results" aria-expanded="true" aria-activedescendant={results[selected] ? `result-${results[selected].slug}` : undefined} onChange={e => { setQuery(e.target.value); setSelected(0); }} onKeyDown={e => { if (e.key === 'ArrowDown' || e.key === 'ArrowUp') { e.preventDefault(); const next = (selected + (e.key === 'ArrowDown' ? 1 : -1) + results.length) % Math.max(1, results.length); setSelected(next); resultRefs.current[next]?.scrollIntoView({ block: 'nearest' }); } if (e.key === 'Enter') resultRefs.current[selected]?.click(); }} /><button onClick={closeSearch} className="escape-key">esc</button></div><div className="search-results" id="search-results" role="listbox" aria-label="Documentation results"><p className="results-label">{query ? `${results.length} results` : 'Explore the documentation'}</p>{results.length ? results.map((d, i) => <Link ref={el => { resultRefs.current[i] = el; }} href={d.href} id={`result-${d.slug}`} role="option" aria-selected={selected === i} key={d.slug} className={`search-result ${i === selected ? 'selected' : ''}`} onMouseMove={() => setSelected(i)} onClick={() => { closeSearch(); setMobile(false); }}><DocIcon name={d.icon} /><span><strong>{d.title}</strong><small>{d.section} · {d.description}</small></span><CornerDownLeft size={15} /></Link>) : <div className="no-results"><Search size={24} /><strong>No pages found</strong><p>Try “installation”, “functions”, or “native”.</p></div>}</div><div className="search-footer"><span><kbd>↑</kbd><kbd>↓</kbd> to navigate</span><span><CornerDownLeft size={12} /> to open</span><span><Command size={12} /> K to toggle</span></div></div>
    </dialog>
  </>;
}
function CircleFeedback() { return <MessageSquare size={14} />; }
