import { BootstrapOptions } from '@angular/core';
import { bootstrapApplication } from '@angular/platform-browser';
import { AppComponent } from './app/app.component';
import { config } from './app/app.config.server';

export default function bootstrap(options?: BootstrapOptions) {
  return bootstrapApplication(AppComponent, {
    ...config,
    ...options
  });
}
