# Ladoguide Frontend Architecture Documentation

## Overview

Ladoguide frontend is built as a scalable, SEO-friendly platform ready for mobile app integration. The architecture follows separation of concerns with modular components and optimized performance.

## 🏗️ Architecture Principles

### 1. Separation of Concerns
- **Blade**: Server-side rendering for SEO content
- **JavaScript**: UI interactions and map logic
- **API**: Data source for mobile app integration
- **CSS**: Styling with performance optimizations

### 2. Folder Structure
```
resources/
├── views/
│   ├── layouts/
│   │   └── frontend.blade.php          # Main layout
│   └── frontend/
│       ├── components/
│       │   ├── header.blade.php         # Navigation
│       │   ├── footer.blade.php         # Footer
│       │   ├── hero.blade.php          # Hero sections
│       │   ├── places.blade.php        # Place cards
│       │   └── map.blade.php           # Map components
│       ├── places/
│       │   └── detail-seo.blade.php    # SEO-optimized detail
│       └── home-seo.blade.php          # SEO-optimized home
├── js/
│   ├── frontend.js                     # Main frontend logic
│   ├── api.js                         # API communication
│   └── map.js                         # Map module
└── css/
    └── frontend.css                   # Custom styles
```

### 3. Component System
- **Modular**: Each component is self-contained
- **Reusable**: Components can be used across pages
- **Configurable**: Pass data via parameters
- **SEO-friendly**: Server-side rendered with structured data

## 🗺️ Map Module

### Features
- **Clustering**: Groups nearby markers
- **Custom Icons**: Dynamic icons based on place type/vibe
- **Search Integration**: Real-time search functionality
- **Performance Optimized**: Lazy loading and efficient rendering
- **Mobile Ready**: Touch interactions and responsive design

### Usage
```javascript
const map = new LadoguideMap('map-container', {
    center: [21.0285, 105.8542],
    zoom: 6,
    enableClustering: true,
    customIcons: true
});

map.setPlaces(places);
```

## 🔌 API Integration

### Endpoints
- **Places**: `/api/places` - Search, filter, pagination
- **Categories**: `/api/areas`, `/api/types`, `/api/vibes`
- **User**: `/api/user/favorites`, `/api/user/reviews`
- **Analytics**: `/api/analytics/*` - Track interactions

### Mobile App Support
- **RESTful API**: Standard REST endpoints
- **Authentication**: Sanctum tokens for mobile
- **Caching**: Response caching for performance
- **Rate Limiting**: Prevent abuse

## 🎯 SEO Optimization

### Meta Tags
- **Dynamic**: Context-aware meta descriptions
- **Open Graph**: Social media sharing
- **Twitter Cards**: Optimized for Twitter
- **Canonical URLs**: Prevent duplicate content

### Structured Data
- **JSON-LD**: Schema.org markup
- **Place Schema**: TouristAttraction type
- **Breadcrumb**: Navigation structure
- **Reviews**: AggregateRating schema

### Performance
- **Lazy Loading**: Images and components
- **Code Splitting**: Separate chunks for different features
- **Tree Shaking**: Remove unused code
- **Minification**: Optimized production builds

## 🎨 Component Library

### Hero Sections
```blade
@include('frontend.components.hero', [
    'type' => 'home|category|place',
    'title' => 'Page Title',
    'description' => 'Page description'
])
```

### Place Cards
```blade
@include('frontend.components.places', [
    'places' => $places,
    'title' => 'Section Title',
    'showAllButton' => true,
    'pagination' => $paginator
])
```

### Map Components
```blade
@include('frontend.components.map', [
    'places' => $places,
    'showFilters' => true,
    'showSearch' => true
])
```

## 📱 Mobile App Integration

### API Structure
```
/api/v1/
├── places/
│   ├── GET /                 # List with filters
│   ├── GET /{id}            # Place details
│   ├── GET /featured         # Featured places
│   ├── GET /search           # Search functionality
│   └── GET /nearby          # Nearby places
├── categories/
│   ├── GET /areas           # Area categories
│   ├── GET /types           # Type categories
│   └── GET /vibes           # Vibe categories
└── user/
    ├── GET /favorites       # User favorites
    ├── POST /favorites      # Toggle favorite
    └── POST /reviews        # Add review
```

### Authentication
- **Sanctum Tokens**: Secure API access
- **Refresh Tokens**: Long-lived sessions
- **Rate Limiting**: Prevent abuse
- **CORS**: Cross-origin requests

## 🚀 Performance Optimizations

### Frontend
- **Lazy Loading**: Images and components
- **Code Splitting**: Separate chunks for features
- **Tree Shaking**: Remove unused code
- **Caching**: Browser and CDN caching
- **Compression**: Gzip/Brotli compression

### Backend
- **Database Indexing**: Optimized queries
- **Response Caching**: Redis/Memcached
- **Query Optimization**: Eager loading
- **API Rate Limiting**: Prevent abuse

## 🛠️ Development Workflow

### Build Process
```bash
npm run dev          # Development server
npm run build        # Production build
npm run watch        # Watch for changes
```

### Asset Pipeline
- **Vite**: Fast build tool
- **PostCSS**: CSS processing
- **Tailwind**: Utility-first CSS
- **Autoprefixer**: Browser compatibility

## 📊 Analytics Integration

### Tracking
- **Page Views**: Track all page visits
- **User Interactions**: Clicks, favorites, shares
- **Search Queries**: Track search behavior
- **Map Interactions**: Marker clicks, zoom levels

### Privacy
- **GDPR Compliant**: User consent
- **Data Anonymization**: Remove PII
- **Cookie Management**: Transparent usage

## 🔧 Configuration

### Environment Variables
```env
# API Configuration
API_VERSION=v1
API_RATE_LIMIT=1000
CACHE_TTL=3600

# Map Configuration
MAP_DEFAULT_LAT=21.0285
MAP_DEFAULT_LNG=105.8542
MAP_DEFAULT_ZOOM=6

# Performance
LAZY_LOADING=true
CODE_SPLITTING=true
MINIFICATION=true
```

## 🌐 Internationalization

### Multi-language Support
- **Vietnamese**: Primary language
- **English**: Secondary language
- **Dynamic Loading**: Load translations on demand
- **RTL Support**: Ready for Arabic/Hebrew

## 🔒 Security Features

### Frontend
- **CSRF Protection**: Form submissions
- **XSS Prevention**: Input sanitization
- **Content Security Policy**: Restrict resources
- **HTTPS Only**: Secure connections

### API
- **Authentication**: Sanctum tokens
- **Authorization**: Role-based access
- **Rate Limiting**: Prevent abuse
- **Input Validation**: Request sanitization

## 📱 Responsive Design

### Breakpoints
- **Mobile**: < 768px
- **Tablet**: 768px - 1024px
- **Desktop**: > 1024px
- **Large**: > 1280px

### Features
- **Touch Gestures**: Swipe, pinch zoom
- **Viewport Meta**: Proper mobile rendering
- **Progressive Enhancement**: Works without JavaScript
- **Accessibility**: WCAG 2.1 AA compliance

## 🧪 Testing Strategy

### Frontend Testing
- **Unit Tests**: Component testing
- **Integration Tests**: API integration
- **E2E Tests**: User journey testing
- **Performance Tests**: Load testing

### Tools
- **Jest**: JavaScript testing
- **Cypress**: E2E testing
- **Lighthouse**: Performance auditing
- **BrowserStack**: Cross-browser testing

## 📈 Monitoring & Analytics

### Performance Monitoring
- **Core Web Vitals**: LCP, FID, CLS
- **Error Tracking**: JavaScript errors
- **API Performance**: Response times
- **User Experience**: Real user monitoring

### Business Metrics
- **Conversion Rates**: User actions
- **Engagement**: Time on site
- **Retention**: Return visitors
- **Feature Usage**: Popular features

## 🔄 Future Enhancements

### Planned Features
- **PWA Support**: Offline functionality
- **WebSockets**: Real-time updates
- **AI Recommendations**: Personalized content
- **AR Integration**: Augmented reality features

### Scalability
- **Microservices**: Service separation
- **CDN Integration**: Global distribution
- **Load Balancing**: High availability
- **Database Sharding**: Horizontal scaling

---

This architecture provides a solid foundation for a scalable travel platform that's optimized for both users and search engines, while maintaining the flexibility needed for future mobile app integration and feature expansion.
