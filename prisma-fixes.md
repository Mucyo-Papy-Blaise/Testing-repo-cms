# Prisma TypeScript Compilation Fixes

## Overview
You're experiencing multiple TypeScript compilation errors in your NestJS project with Prisma. Here are the systematic fixes needed:

## 1. Update Prisma Schema

First, ensure your `schema.prisma` includes proper relationships and enums:

```prisma
// Add these enums if missing
enum user_status {
  ACTIVE
  INACTIVE
  PENDING
}

enum user_role {
  ADMIN
  USER
  MANAGER
}

enum Status {
  ACTIVE
  INACTIVE
  DRAFT
  PUBLISHED
}

// Update your models with proper relationships
model user {
  id        Int           @id @default(autoincrement())
  email     String        @unique
  password  String
  name      String?
  status    user_status   @default(ACTIVE)
  role      user_role     @default(USER)
  companyId Int?
  company   company?      @relation(fields: [companyId], references: [id])
  createdAt DateTime      @default(now())
  updatedAt DateTime      @updatedAt
  
  @@map("user")
}

model company {
  id        Int              @id @default(autoincrement())
  name      String
  status    user_status      @default(ACTIVE)
  createdAt DateTime         @default(now())
  updatedAt DateTime         @updatedAt
  
  // Relations
  user      user[]           // Note: plural 'user' not 'users'
  features  companyfeature[] // Note: lowercase
  
  @@map("company")
}

model companyfeature {
  id        Int     @id @default(autoincrement())
  companyId Int
  featureId Int
  enabled   Boolean @default(true)
  
  company   company @relation(fields: [companyId], references: [id])
  
  @@map("companyfeature")
}

model portfolioitem {
  id          Int      @id @default(autoincrement())
  title       String
  description String?
  status      Status   @default(DRAFT)
  createdAt   DateTime @default(now())
  updatedAt   DateTime @updatedAt
  
  images      portfolioimage[]
  categories  portfoliocategory[]
  clients     portfolioclient[]
  features    portfoliofeature[]
  
  @@map("portfolioitem")
}

model portfolioimage {
  id            Int           @id @default(autoincrement())
  portfolioId   Int
  imageUrl      String
  
  portfolio     portfolioitem @relation(fields: [portfolioId], references: [id])
  
  @@map("portfolioimage")
}

model portfoliocategory {
  id          Int           @id @default(autoincrement())
  portfolioId Int
  categoryId  Int
  
  portfolio   portfolioitem @relation(fields: [portfolioId], references: [id])
  
  @@map("portfoliocategory")
}

model portfolioclient {
  id          Int           @id @default(autoincrement())
  portfolioId Int
  clientId    Int
  
  portfolio   portfolioitem @relation(fields: [portfolioId], references: [id])
  
  @@map("portfolioclient")
}

model portfoliofeature {
  id          Int           @id @default(autoincrement())
  portfolioId Int
  featureId   Int
  
  portfolio   portfolioitem @relation(fields: [portfolioId], references: [id])
  
  @@map("portfoliofeature")
}
```

## 2. Fix JWT Strategy

Update `src/auth/strategies/jwt.strategy.ts`:

```typescript
import { ExtractJwt, Strategy } from 'passport-jwt';
import { PassportStrategy } from '@nestjs/passport';
import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service';

@Injectable()
export class JwtStrategy extends PassportStrategy(Strategy) {
  constructor(private prisma: PrismaService) {
    super({
      jwtFromRequest: ExtractJwt.fromAuthHeaderAsBearerToken(),
      ignoreExpiration: false,
      secretOrKey: process.env.JWT_SECRET,
    });
  }

  async validate(payload: any) {
    const user = await this.prisma.user.findUnique({
      where: { id: payload.sub },
      include: {
        company: {
          include: {
            features: true, // Changed from 'features' to proper relation
          },
        },
      },
    });

    if (!user) {
      return null;
    }

    // Check company status if user has a company
    if (user.company && user.company.status !== 'ACTIVE') {
      return null;
    }

    return {
      userId: user.id,
      email: user.email,
      role: user.role,
      status: user.status,
      company: user.company,
    };
  }
}
```

## 3. Fix Companies Service

Update `src/company/companies.service.ts`:

```typescript
import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';

@Injectable()
export class CompaniesService {
  constructor(private prisma: PrismaService) {}

  async create(createCompanyDto: any) {
    return this.prisma.company.create({
      data: {
        name: createCompanyDto.name,
        status: createCompanyDto.status || 'ACTIVE',
        // Remove 'features' from here - handle separately
      },
      include: {
        features: true, // Changed from 'features' to proper relation name
      },
    });
  }

  async findAll() {
    return this.prisma.company.findMany({
      include: {
        features: true,
        _count: {
          select: {
            user: true, // Changed from 'users' to 'user'
          },
        },
      },
    });
  }

  async findOne(id: number) {
    return this.prisma.company.findUnique({
      where: { id },
      include: {
        features: true,
        _count: {
          select: {
            user: true, // Changed from 'users' to 'user'
          },
        },
      },
    });
  }

  async update(id: number, updateCompanyDto: any) {
    // Handle features separately if needed
    const { features, ...companyData } = updateCompanyDto;
    
    const company = await this.prisma.company.update({
      where: { id },
      data: companyData,
      include: {
        features: true,
      },
    });

    // Handle features update if provided
    if (features) {
      // Delete existing features
      await this.prisma.companyfeature.deleteMany({
        where: { companyId: id },
      });

      // Create new features
      const createdFeatures = await this.prisma.companyfeature.createMany({
        data: features.map((feature: any) => ({
          companyId: id,
          featureId: feature.featureId,
          enabled: feature.enabled ?? true,
        })),
      });
    }

    return company;
  }

  async findCompaniesWithCounts() {
    return this.prisma.company.findMany({
      include: {
        _count: {
          select: {
            user: true, // Changed from 'users' to 'user'
          },
        },
      },
    });
  }
}
```

## 4. Fix Portfolio DTOs

Update `src/portfolio/dto/create-portfolio.dto.ts`:

```typescript
import { IsString, IsOptional, IsEnum } from 'class-validator';

// Define the Status enum locally or import from a shared types file
export enum Status {
  ACTIVE = 'ACTIVE',
  INACTIVE = 'INACTIVE',
  DRAFT = 'DRAFT',
  PUBLISHED = 'PUBLISHED',
}

export class CreatePortfolioDto {
  @IsString()
  title: string;

  @IsString()
  @IsOptional()
  description?: string;

  @IsEnum(Status)
  @IsOptional()
  status?: Status = Status.DRAFT;
}
```

Update `src/portfolio/entities/portfolio.entity.ts`:

```typescript
// Define Status enum locally since it's not exported from Prisma client
export enum Status {
  ACTIVE = 'ACTIVE',
  INACTIVE = 'INACTIVE',
  DRAFT = 'DRAFT',
  PUBLISHED = 'PUBLISHED',
}

export class Portfolio {
  id: number;
  title: string;
  description?: string;
  status: Status;
  createdAt: Date;
  updatedAt: Date;
}
```

## 5. Fix Portfolio Services

Update all portfolio service files to use lowercase model names:

### `src/portfolio/portfolio-feature.service.ts`:
```typescript
// Replace all instances of 'portfolioFeature' with 'portfoliofeature'
return this.prisma.portfoliofeature.create({ // lowercase
  data: createPortfolioFeatureDto,
});

return this.prisma.portfoliofeature.findMany({ // lowercase
  where: { portfolioId },
});

// Apply this change to all methods in the file
```

### `src/portfolio/portfolio.service.ts`:
```typescript
// Replace all instances with lowercase versions:
// portfolioItem → portfolioitem
// portfolioImage → portfolioimage
// portfolioCategory → portfoliocategory
// portfolioClient → portfolioclient
// portfolioFeature → portfoliofeature

const existing = await this.prisma.portfolioitem.findFirst({ // lowercase
  where: { id },
});

const created = await this.prisma.portfolioitem.create({ // lowercase
  data: createPortfolioDto,
});

// Apply this pattern throughout the entire file
```

## 6. Regenerate Prisma Client

After updating your schema, run:

```bash
npx prisma generate
npx prisma db push  # or npx prisma migrate dev
```

## 7. Summary of Changes

1. **Schema Updates**: Added missing enums and proper relationships
2. **Model Names**: Use lowercase names as generated by Prisma
3. **Relations**: Fixed `users` → `user`, added proper `features` relation
4. **Enum Handling**: Define Status enum locally since Prisma doesn't export it
5. **Include Statements**: Fixed to match actual schema relationships

## Commands to Run

```bash
# 1. Update your Prisma schema with the changes above
# 2. Generate new Prisma client
npx prisma generate

# 3. Apply schema changes to database
npx prisma db push
# OR if using migrations:
npx prisma migrate dev --name fix-schema

# 4. Restart your development server
npm run start:dev
```

These fixes should resolve all 41 TypeScript compilation errors you're experiencing.