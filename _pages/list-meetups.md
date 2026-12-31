---
title: "Meetups"
layout: meetups
permalink: "/events/"
redirect_from: /hacknights/
---

<section>
  <header>
    <h2>Upcoming Meetups</h2>
  </header>
  {% if page.upcoming_meetups.size > 0 %}
  <div id="meetupsGrid" class="card-grid">
    {% for event in page.upcoming_meetups limit: 3 %}
      {% include meetup-card.html event=event upcoming=true %}
    {% endfor %}
  </div>
  {% endif %}
  <p>All upcoming events will be listed on the <a href="https://guild.host/civic-tech-toronto/events" target="_blank" rel="noopener">Events Registration Page<span aria-hidden="true">&nbsp;↗</span></a></p>
</section>
